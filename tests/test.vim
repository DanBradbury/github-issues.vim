vim9script

execute 'set rtp^=. columns=100 lines=32'
setenv('PATH', getcwd() .. '/tests:' .. getenv('PATH'))
const LOG = tempname()
setenv('GH_TEST_LOG', LOG)
runtime plugin/github_issues.vim

def Await(pattern: string): void
  for i in range(200)
    sleep 10m
    if !empty(popup_list()) && join(getbufline(winbufnr(popup_list()[0]), 1, '$')) =~# pattern
      return
    endif
  endfor
  throw 'Timed out waiting for ' .. pattern
enddef

def Press(keys: string): void
  feedkeys(keys, 'xt')
enddef

def WaitForSend(): void
  for i in range(200)
    sleep 10m
    if !b:github_issue_sending
      return
    endif
  endfor
  throw 'Timed out waiting for issue creation'
enddef

GithubIssues
Await('Bug report')
Press('y')
assert_equal('https://example.com/test/local/issues/23', getreg('"'))
Press('1')
assert_equal('Second', getline('$'))
assert_false(&modifiable)
Press('q')

GithubIssues *
Await('org/remote')
Press("/remote\<CR>1")
Await('No open issues')
Press('n')
assert_equal('org/remote', b:github_issue_repo)
assert_equal('markdown', &filetype)
GithubIssueSubmit
assert_equal([], popup_list())
Press('gL')
Await('good first issue')
Press('1')
assert_equal('Labels: good first issue', getline(2))
const TITLE = 'Fix "search" | $(echo value)'
setline(1, 'Title: ' .. TITLE)
setline(3, 'Assignees: @me, octocat')
setline(5, ['**Body**', '', 'Second line'])
Press('gS')
Await('Y publish')
Press('n')
assert_false(filereadable(LOG))
GithubIssueSubmit
Press('Y')
GithubIssueSubmit
WaitForSend()
assert_equal('https://example.com/org/remote/issues/42', b:github_issue_url)
assert_false(&modifiable)
GithubIssueSubmit
assert_equal(['issue', 'create', '--repo', 'org/remote', '--title', TITLE,
  '--body-file', '-', '--label', 'good first issue', '--assignee', '@me', '--assignee', 'octocat'], readfile(LOG))
assert_equal(['**Body**', '', 'Second line'], readfile(LOG .. '.body'))

GithubIssueCreate
Await('org/remote')
Press('2')
assert_equal('org/remote', b:github_issue_repo)
GithubIssueCreate test/error
setline(1, 'Title: Retry me')
GithubIssueSubmit
Press('Y')
WaitForSend()
assert_equal('', b:github_issue_url)
assert_true(&modifiable)
assert_equal('Title: Retry me', getline(1))
const DRAFT = bufnr()
close
GithubIssueDrafts
Await('Retry me')
Press("/retry\<CR>1")
assert_equal(DRAFT, bufnr())
assert_equal('Title: Retry me', getline(1))
delete(LOG)
delete(LOG .. '.body')
if !empty(v:errors)
  for error in v:errors
    echomsg error
  endfor
  cquit
endif
qa!
