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

def WaitForSend(draft: number): void
  for i in range(200)
    sleep 10m
    if !getbufvar(draft, 'github_issue_sending')
      return
    endif
  endfor
  throw 'Timed out waiting for issue creation'
enddef

GithubIssues
Await('Bug report')
Press('R')
Press("/team/older\<CR>")
Await('team/older-repository')
Press('1')
Await('team/older-repository.*Open issues.*Bug report')
Press('hh')
Await('test/local.*Bug report')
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
WaitForSend(bufnr())
assert_equal('https://example.com/org/remote/issues/42', b:github_issue_url)
assert_false(&modifiable)
assert_equal(['**Body**', '', 'Second line', '', 'Issue created:',
  'https://example.com/org/remote/issues/42'], getline(5, '$'))
GithubIssueSubmit
assert_equal(['issue', 'create', '--repo', 'org/remote', '--title', TITLE,
  '--body-file', '-', '--label', 'good first issue', '--assignee', '@me', '--assignee', 'octocat'], readfile(LOG))
assert_equal(['**Body**', '', 'Second line'], readfile(LOG .. '.body'))

GithubIssueCreate test/hidden
setline(1, 'Title: Hidden draft')
setline(5, 'Hidden body')
const HIDDEN_DRAFT = bufnr()
GithubIssueSubmit
Press('Y')
close
const OTHER_BUFFER = bufnr()
const OTHER_LINES = getline(1, '$')
WaitForSend(HIDDEN_DRAFT)
assert_equal(OTHER_BUFFER, bufnr())
assert_equal(OTHER_LINES, getline(1, '$'))
assert_equal(['Hidden body', '', 'Issue created:', 'https://example.com/test/hidden/issues/42'],
  getbufline(HIDDEN_DRAFT, 5, '$'))
assert_false(getbufvar(HIDDEN_DRAFT, '&modifiable'))

GithubIssueCreate
for i in range(200)
  sleep 10m
  if empty(popup_list())
    break
  endif
endfor
assert_equal('test/local', b:github_issue_repo)
setline(1, 'Title: Keep me')
setline(5, 'Keep this body')
Press('gR')
Await('team/older-repository')
Press("/older\<CR>1")
assert_equal('team/older-repository', b:github_issue_repo)
assert_match('team/older-repository', bufname())
assert_equal('Title: Keep me', getline(1))
assert_equal('Keep this body', getline(5))
Press('gS')
Await('Create issue.*team/older-repository')
Press('n')

GithubIssueCreate *
Await('org/remote')
Press('2')
assert_equal('org/remote', b:github_issue_repo)
setenv('GH_TEST_OUTSIDE', '1')
GithubIssues
Await('team/older-repository')
Press('2')
Await('org/remote.*No open issues')
Press('q')
GithubIssueCreate
Await('team/older-repository')
Press('G')
Press("\<CR>")
assert_equal('team/older-repository', b:github_issue_repo)
setenv('GH_TEST_AUTH_ERROR', '1')
GithubIssues
Await('gh auth login')
setenv('GH_TEST_AUTH_ERROR', '')
Press('r')
Await('team/older-repository')
Press('q')
setenv('GH_TEST_OUTSIDE', '')
GithubIssueCreate test/error
setline(1, 'Title: Retry me')
GithubIssueSubmit
Press('Y')
WaitForSend(bufnr())
assert_equal('', b:github_issue_url)
assert_true(&modifiable)
assert_equal('Title: Retry me', getline(1))
assert_equal([''], getline(5, '$'))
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
