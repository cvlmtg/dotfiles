# git status (evitiamo gs per non mascherare ghostscript)

function g
  set -l has_staged_files (git status --porcelain 2>/dev/null | grep -E '^(M|A|D|R)' | wc -l)
  set -l has_files (git status --porcelain 2>/dev/null | grep -E '^ M' | wc -l)

  if test -n "$argv"
    set -l file $argv[1]

    if test -f "$file" -o -d "$file" -o -n "$(git ls-files "$file" 2>/dev/null)"
      git add -A -- $argv
    else
      git $argv
    end
    return
  end

  if test $has_staged_files -gt 0
    git diff --staged --ignore-cr-at-eol
    git status
    return
  end

  if test $has_files -gt 0
    if test -n "$argv"
      git diff --ignore-cr-at-eol $argv
    else
      git diff --ignore-cr-at-eol
      git status
    end
    return
  end

  git status
end
