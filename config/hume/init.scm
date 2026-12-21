(load-plugin! "core:stdlib")
(load-plugin! "core:pickers")
(load-plugin! "core:buffer-words")
(load-plugin! "core:vim-keybind")
(load-plugin! "cvlmtg/grep.hume")
(load-plugin! "core:plum")
(load-plugin! "core:help")
(load-plugin! "core:lsp" #:config (hash 'inlay-hints #t))
(load-plugin! "core:lsp-install")
(load-plugin! "core:undotree")
(load-plugin! "core:git-diff")
(load-plugin! "core:colorizer")
(load-plugin! "core:markdown")

; ---------------------------------------------------------------------

(configure-statusline!
  '("Position" "custom:git-branch" "FilePath" "Language" "ReadOnly" "DirtyIndicator")
  '()
  '("MacroRecording" "Pipe" "SearchMatches" "Diagnostics" "Zoom" "KittyProtocol" "Separator" "Mode"))

(set-option! "session-root" (or (call! "stdlib/git-toplevel") (cwd)))
(set-option! "session-persist" #t)
(set-option! "undo-persist" #t)

(set-option! "hook-viewport-debounce-ms" 20)
(set-option! "whitespace-space" "trailing")
(set-option! "whitespace-tab" "all")
(set-option! "indent-style" "soft")
(set-option! "indent-width" 2)
(set-option! "gutter-signs" "always:2")

; ---------------------------------------------------------------------

(bind-key! 'normal "space space" "lsp/goto-definition")
(bind-key! 'normal "space m" "pickers/git-modified")
(bind-key! 'normal "space b" "pickers/buffers")
(bind-key! 'normal "space f" "pickers/files")
(bind-key! 'normal "space u" "undotree/toggle")
(bind-key! 'normal "space g" "grep/picker")
(bind-key! 'normal "space k" "lsp/hover")
(bind-key! 'normal "enter" "fold-toggle")
(bind-key! 'normal "{" "tab-goto-prev")
(bind-key! 'normal "}" "tab-goto-next")
(bind-key! 'normal "\\" "buffer-goto-alternate")

(define-command! "copy-buffer-path"
  "Copy the current buffer's absolute path to the clipboard register (c)."
  (lambda (pane)
    (let ([path (buffer-path pane)])
      (when path ; check for unsaved buffers
        (write-register! "c" (list path))))))

(bind-key! 'normal "space p" "copy-buffer-path")

(define-typed-command! "trim-trailing"
  "Remove trailing spaces and tabs."
  (lambda (pane)
    (when (selections-charwise? pane)
      (call! "select-all" pane))
    (when (call! "sift-within" pane "(?m)[ \t]+$")
      (call! "delete-char-forward" pane)
      (call! "keep-primary-selection" pane))))

; LSP -----------------------------------------------------------------

(for-each
  (lambda (lang)
    (set-language-servers! lang
      '("typescript-language-server" "vscode-eslint-language-server")))
  '("javascript" "jsx" "typescript" "tsx"))

; TAB -----------------------------------------------------------------

; Complete after a letter; insert a tab everywhere else (start of line,
; after whitespace/punctuation).
(define (letter-before-cursor? pane)
  (let ([head (call! "stdlib/cursor-char-offset" (pane-selections pane))])
    (and head
         (let* ([line (char-offset->line pane head)]
                [col  (- head (line->char-offset pane line))])
           (and (> col 0)
                (char-alphabetic?
                  (string-ref (car (buffer-lines pane
                                                 #:range (hash 'start-line line 'end-line (+ line 1))))
                              (- col 1))))))))

(define-command! "tab-or-complete"
  "Complete after a letter, otherwise insert a tab."
  (lambda (pane)
    (if (letter-before-cursor? pane)
        (call! "completion-trigger" pane)
        (insert-key! pane "tab"))))

(bind-key! 'insert "tab" "tab-or-complete")

(define (line-has-text? line)
  (not (string-null? (string-trim-both line))))

(define (selection-lines pane sel)
  (let ([a (selection-anchor sel)]
        [h (selection-head sel)])
    (buffer-lines pane
                  #:range (hash 'start-line (char-offset->line pane (min a h))
                                'end-line (+ (char-offset->line pane (max a h)) 1)))))

; `indent`/`unindent` act on whole lines but skip blank ones (empty or
; whitespace-only), so a linewise selection covering nothing but blank lines
; leaves the buffer untouched — gating on linewise alone makes the key dead
; there instead of falling through to the pane focus.
(define (indent-would-edit? pane)
  (and (selections-linewise? pane)
       (let ([sels (pane-selections pane)])
         (and sels
              (find line-has-text?
                    (apply append
                           (map (lambda (sel) (selection-lines pane sel))
                                sels)))))))

(define-command! "indent-or-focus-pane"
  "Indent when every selection is linewise with text, otherwise focus the next pane."
  (lambda (pane)
    (if (indent-would-edit? pane)
        (call! "indent" pane)
        (call! "pane-focus-next" pane))))

(define-command! "unindent-or-focus-pane"
  "Unindent when every selection is linewise with text, otherwise focus the next pane."
  (lambda (pane)
    (if (indent-would-edit? pane)
        (call! "unindent" pane)
        (call! "pane-focus-prev" pane))))

; Without the kitty protocol, Tab and Ctrl-i are the same byte (0x09), so
; rebinding "tab" here also removes jump-forward from the keyboard entirely.
(bind-key! 'normal "tab" "indent-or-focus-pane")
(bind-key! 'normal "shift-tab" "unindent-or-focus-pane")

; GIT DIFF ------------------------------------------------------------

; Off when inline diff is on, pointing the gutter signs back at HEAD first (the
; ref is shared with the signs; show-inline-diff sets it, the toggle then turns
; inline off). Otherwise on against the index (":0", stage 0) when the file has
; staged changes (`git diff --cached --quiet -- <file>` exits 1), so it shows
; what a plain `git diff` shows, and works for a file HEAD does not have yet.
; Without staged changes, on against HEAD when the tree is dirty
; (`git diff --quiet` exits 1), HEAD^ when it is clean (exits 0).
(define (log-git-diff-failure result)
  (log! 'warning (string-append "git diff failed: " (string-trim-both (hashmap-ref result 'stderr)))))

(define-command! "toggle-inline-diff-auto"
  "Toggle inline git diff: against the index when the file has staged changes, else against HEAD when the tree is dirty, HEAD^ when clean."
  (lambda (pane)
    (if (call! "git-diff/inline-diff?" pane)
        (begin
          (call! "git-diff/show-inline-diff" pane "HEAD")
          (call! "git-diff/toggle-inline-diff" pane))
        (let ([path (buffer-path pane)])
          (when path
            (let ([cwd (path-parent path)])
              (spawn-async! "git" (list "diff" "--cached" "--quiet" "--" (path-file-name path))
                (lambda (staged)
                  (let ([code (hashmap-ref staged 'exit)])
                    (cond [(equal? code 1) (call! "git-diff/show-inline-diff" pane ":0")]
                          [(equal? code 0)
                           (spawn-async! "git" '("diff" "--quiet" "HEAD")
                             (lambda (result)
                               (let ([code (hashmap-ref result 'exit)])
                                 (cond [(equal? code 0) (call! "git-diff/show-inline-diff" pane "HEAD^")]
                                       [(equal? code 1) (call! "git-diff/show-inline-diff" pane "HEAD")]
                                       [else (log-git-diff-failure result)])))
                             #:cwd cwd)]
                          [else (log-git-diff-failure staged)])))
                #:cwd cwd)))))))

(bind-key! 'normal "space d" "toggle-inline-diff-auto")

; MARKDOWN ------------------------------------------------------------

(define-command! "markdown-follow-or-fold"
  "Follow the Markdown link under the cursor, else toggle the fold starting on its line."
  (lambda (pane)
    (unless (call! "markdown/follow-link" pane)
      (call! "fold-toggle" pane))))

(bind-key! 'normal "enter" "markdown-follow-or-fold" #:keymap "markdown-keys")

(register-hook! 'on-language-set
  (lambda (buffer lang)
    (if (and (equal? lang "markdown") (not (equal? (buffer-name buffer) "[help]")))
        (attach-keymap! buffer "markdown-keys")
        (detach-keymap! buffer "markdown-keys"))))
