vim9script

import './github_issues/picker.vim' as ui

const TIPS = ['n          New issue', 'Enter      Read issue', 'o          Open in browser',
  'y          Copy URL to unnamed register', 'R          Switch repository']

def Picker(): void
  ui.Open('GitHub Issues', get(g:, 'github_issues_window_size', 76), get(g:, 'github_issues_window_side', 'center'))
enddef

def Web(repo: string, number: string): void
  ui.Run(['gh', 'issue', 'view', number, '--repo', repo, '--web'], (err, _) => {
    if !empty(err)
      echomsg err
    endif
  })
enddef

def Labels(): void
  if !&modifiable || getline(2) !~# '^Labels:'
    echomsg 'Line 2 must start with Labels:'
    return
  endif
  var draft: number = bufnr()
  var repo: string = b:github_issue_repo
  Picker()
  def Load(): void
    ui.Json(['label', 'list', '--repo', repo, '--limit', '200', '--json', 'name'], (labels) => {
      ui.Rows(mapnew(labels, (_, label) => ({text: label.name})), 'No labels')
    })
  enddef
  def Handle(key: string, row: dict<any>): void
    if key ==# 'enter' && !empty(row)
      ui.Close()
      if bufnr() != draft || !&modifiable
        return
      endif
      var labels: list<string> = split(trim(strpart(getline(2), 7)), '\s*,\s*')
      var i: number = index(labels, row.text)
      if i < 0
        labels->add(row.text)
      else
        remove(labels, i)
      endif
      setline(2, 'Labels: ' .. join(labels, ', '))
    endif
  enddef
  ui.Push(repo .. '  ›  Toggle label', Load, Handle, ['Enter      Add or remove label'])
enddef

def Send(draft: number, args: list<string>, body: string): void
  setbufvar(draft, 'github_issue_sending', true)
  setbufvar(draft, '&modifiable', false)
  echomsg 'Creating issue…'
  ui.Run(args, (err, output) => {
    var url: string = matchstr(output, 'https\?://[^[:space:]]*/issues/\d\+')
    if bufexists(draft)
      setbufvar(draft, 'github_issue_sending', false)
      setbufvar(draft, 'github_issue_url', url)
      if !empty(url)
        setbufvar(draft, '&modifiable', true)
        appendbufline(draft, '$', ['', 'Issue created:', url])
      endif
      setbufvar(draft, '&modifiable', empty(url))
    endif
    if !empty(url)
      echomsg 'Created ' .. url
    else
      echohl ErrorMsg
      echomsg empty(err) ? 'No URL returned. Check GitHub before retrying.' : err
      echohl None
    endif
  }, getcwd(), body)
enddef

def Submit(): void
  if !empty(b:github_issue_url)
    echomsg 'Already created ' .. b:github_issue_url
    return
  endif
  if b:github_issue_sending
    echomsg 'Issue creation in progress'
    return
  endif
  var lines: list<string> = getline(1, '$')
  if len(lines) < 4 || lines[0] !~# '^Title:' || lines[1] !~# '^Labels:'
      || lines[2] !~# '^Assignees:' || !empty(trim(lines[3]))
    echomsg 'Keep Title:, Labels:, Assignees: and a blank line above the body.'
    return
  endif
  var title: string = trim(strpart(lines[0], 6))
  if empty(title)
    echomsg 'Add a title on line 1.'
    return
  endif
  var repo: string = b:github_issue_repo
  var args: list<string> = ['gh', 'issue', 'create', '--repo', repo, '--title', title, '--body-file', '-']
  for label in split(trim(strpart(lines[1], 7)), '\s*,\s*')
    args->extend(['--label', label])
  endfor
  for user in split(trim(strpart(lines[2], 10)), '\s*,\s*')
    args->extend(['--assignee', user])
  endfor
  var body: string = join(lines[4 :], "\n")
  var draft: number = bufnr()
  var tick: number = b:changedtick
  def Handle(key: string, _: dict<any>): void
    if key ==# 'Y'
      ui.Close()
      if bufnr() != draft || b:changedtick != tick || b:github_issue_sending || !empty(b:github_issue_url)
        echomsg 'Draft changed. Review it again before submitting.'
        return
      endif
      Send(draft, args, body)
    elseif key ==# 'n'
      ui.Close()
    endif
  enddef
  Picker()
  ui.Push('Create issue  ›  ' .. repo, () => ui.Rows([
    {text: 'Y publish   n keep editing', style: 'WarningMsg'},
    {text: title}, {text: lines[1]}, {text: lines[2]},
  ]), Handle, ['Y          Publish on GitHub', 'n          Keep editing'])
enddef

export def Drafts(): void
  Picker()
  def Load(): void
    var rows: list<dict<any>> = []
    for buf in getbufinfo({bufloaded: 1})
      if has_key(buf.variables, 'github_issue_repo') && empty(buf.variables.github_issue_url)
        var title: string = trim(strpart(getbufline(buf.bufnr, 1)[0], 6))
        var name: string = buf.variables.github_issue_repo .. '  ·  ' .. (empty(title) ? 'Untitled' : title)
        rows->add({text: name, id: buf.bufnr})
      endif
    endfor
    ui.Rows(rows, 'No drafts in this Vim session')
  enddef
  def Handle(key: string, row: dict<any>): void
    if key ==# 'enter' && !empty(row) && bufloaded(row.id)
      ui.Close()
      if bufwinid(row.id) > 0
        win_gotoid(bufwinid(row.id))
      else
        execute 'botright sbuffer ' .. row.id
      endif
    endif
  enddef
  ui.Push('Issue drafts', Load, Handle, ['Enter      Resume editing'])
enddef

def SwitchDraft(): void
  if !&modifiable || b:github_issue_sending || !empty(b:github_issue_url)
    return
  endif
  var draft: number = bufnr()
  Picker()
  ui.Repositories((name) => {
    ui.Close()
    if bufnr() == draft && &modifiable && name !=# b:github_issue_repo
      execute 'keepalt file ' .. fnameescape($'github-issue://{name}/draft-{draft}')
      b:github_issue_repo = name
      echomsg 'Destination changed to ' .. name .. ' · review labels and assignees'
    endif
  })
enddef

def Draft(repo: string): void
  ui.Close()
  if !ui.ValidRepo(repo)
    echoerr 'Use :GithubIssueCreate OWNER/REPO'
    return
  endif
  botright new
  setlocal buftype=nowrite bufhidden=hide noswapfile nomodeline
  execute 'file ' .. fnameescape($'github-issue://{repo}/draft-{bufnr()}')
  b:github_issue_repo = repo
  b:github_issue_sending = false
  b:github_issue_url = ''
  setline(1, ['Title: ', 'Labels: ', 'Assignees: ', '', ''])
  setlocal filetype=markdown
  command! -buffer GithubIssueSubmit Submit()
  command! -buffer GithubIssueLabels Labels()
  command! -buffer GithubIssueRepo SwitchDraft()
  nnoremap <silent> <buffer> gR <Cmd>GithubIssueRepo<CR>
  nnoremap <silent> <buffer> gS <Cmd>GithubIssueSubmit<CR>
  nnoremap <silent> <buffer> gL <Cmd>GithubIssueLabels<CR>
  cursor(1, 7)
  echomsg 'A title · gR repository · gL labels · gS review and submit'
enddef

# Use gh's checkout resolution for both entry points. The lookup page is
# temporary and must not reappear in history when backing out of a picker.
def Resolve(repo: string, Choose: func): void
  if repo ==# '*'
    ui.Repositories(Choose)
    return
  elseif !empty(repo)
    Choose(repo)
    return
  endif
  def Browse(): void
    ui.Reset()
    ui.Repositories(Choose)
  enddef
  def Load(): void
    ui.Request(['gh', 'repo', 'view', '--json', 'nameWithOwner', '--jq', '.nameWithOwner'], (output) => {
      var name: string = trim(output)
      if ui.ValidRepo(name)
        ui.Reset()
        Choose(name)
      else
        Browse()
      endif
    }, (_) => Browse())
  enddef
  ui.Push('Current repository · R search all', Load, (key, _) => {
    if key ==# 'R'
      Browse()
    endif
  }, ['R          Search all repositories'])
enddef

export def Create(repo: string): void
  if !empty(repo) && repo !=# '*'
    Draft(repo)
    return
  endif
  Picker()
  Resolve(repo, Draft)
enddef

def ReadIssue(repo: string, issue: dict<any>): void
  ui.Close()
  botright new
  setlocal buftype=nofile bufhidden=wipe noswapfile nomodeline
  var body: list<string> = split(substitute(issue.body, '\r', '', 'g'), '\n', true)
  setline(1, [$'# {issue.title}', '', $'{repo}  ·  #{issue.number}', issue.url, ''] + body)
  setlocal filetype=markdown nomodifiable nomodified
  nnoremap <silent> <buffer> q <Cmd>close<CR>
enddef

def Issues(repo: string): void
  def Load(): void
    ui.Json(['issue', 'list', '--repo', repo, '--limit', '100', '--json', 'number,title,url,body'], (items) => {
      var rows: list<dict<any>> = mapnew(items, (_, item) => ({text: $'#{item.number}  {item.title}', issue: item}))
      ui.Rows(rows, 'No open issues · n new issue')
    })
  enddef
  def Handle(key: string, row: dict<any>): void
    if key ==# 'R'
      ui.Repositories(Issues)
    elseif key ==# 'n'
      Draft(repo)
    elseif !empty(row)
      if key ==# 'enter'
        ReadIssue(repo, row.issue)
      elseif key ==# 'o'
        Web(repo, string(row.issue.number))
      elseif key ==# 'y'
        setreg('"', row.issue.url)
        echomsg 'Copied ' .. row.issue.url
      endif
    endif
  enddef
  ui.Push(repo .. '  ›  Open issues  ·  n new   R repositories', Load, Handle, TIPS)
enddef

export def Open(repo: string): void
  if ui.Active() && empty(repo)
    ui.Close()
    return
  endif
  if !empty(repo) && repo !=# '*' && !ui.ValidRepo(repo)
    echoerr 'Use :GithubIssues [OWNER/REPO] or :GithubIssues *'
    return
  endif
  Picker()
  Resolve(repo, Issues)
enddef
