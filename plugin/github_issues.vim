vim9script

if exists('g:loaded_github_issues')
  finish
endif
if !has('vim9script') || v:version < 902 || !has('popupwin') || !has('job')
  echoerr 'github-issues.vim requires Vim 9.2 with +popupwin and +job'
  finish
endif

import autoload 'github_issues.vim' as issues
command! -nargs=? GithubIssues issues.Open(<q-args>)
command! -nargs=? GithubIssueCreate issues.Create(<q-args>)
g:loaded_github_issues = 1
command! GithubIssueDrafts issues.Drafts()
