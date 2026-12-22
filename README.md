<div align="center">
  <h1>github-issues.vim</h1>
  <a href="https://www.vim.org"><img alt="Vim 9.2+" src="https://img.shields.io/badge/Vim-9.2%2B-019733?style=flat-square"></a>
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/license-MIT-blue?style=flat-square"></a>
</div>

Create an issue in any repository you can access through GitHub CLI. Check for an existing report, draft in Markdown and review the destination before publishing. The picker uses the same keys as [github-actions.vim](https://github.com/DanBradbury/github-actions.vim). Each plugin works independently.

## Try it

Install Vim 9.2 with popup windows and jobs, install [GitHub CLI](https://cli.github.com/) and run `gh auth login`. From this plugin directory, start Vim with `vim --cmd 'set rtp^=.'`. For a permanent installation put the directory on Vim's runtimepath or in a start package.

1. Run `:GithubIssueCreate` and select a repository, or use `:GithubIssueCreate OWNER/REPO` directly.
2. Press `A` to add a title. Keep the first three field names and the blank line. The body starts on line 5.
3. In Normal mode, press `gL` to toggle a repository label. Separate multiple labels or assignees with commas.
4. Press `gS` to review. Uppercase `Y` publishes to GitHub. Press `n` to keep editing.

```markdown
Title: Preserve the selected run after refresh
Labels: enhancement, help wanted
Assignees: @me

Select the third run and press **r**.
The cursor should stay on the selected run.
```

Drafts live in memory during the Vim session. Close the split with `:close` and reopen it with `:GithubIssueDrafts`. Save a separate copy before quitting Vim if you need one. Failed submissions leave the draft editable. Success records the issue URL and locks the submitted draft.

## Browse before filing

| Command | Destination |
| --- | --- |
| `:GithubIssues` | Current checkout’s open issues |
| `:GithubIssues *` | Repository picker |
| `:GithubIssues OWNER/REPO` | A specific repository |

Use `j/k`, `/` then Enter to filter, `Enter` to read, `n` to draft, `o` to open on GitHub and `y` to copy a URL. Press `r` to refresh, `R` to switch repositories, `h` to go back, `?` for keys and `q` to close. The issue list shows the 100 most recent open issues.

```vim
let g:github_issues_window_side = 'center'  " also left or right
let g:github_issues_window_size = 76
nnoremap <leader>gi <Cmd>GithubIssues<CR>
nnoremap <leader>gn <Cmd>GithubIssueCreate<CR>
```

## Development

Run `vim -Nu NONE -n -i NONE -es -V1 -S tests/test.vim` and `vinter .`. The tests use an offline gh fixture. The picker in `autoload/github_issues/picker.vim` is the same Vim9 module shipped with the Actions plugin. Each copy lives under a separate autoload namespace. Keep GitHub commands and page-specific logic in `autoload/github_issues.vim`.

See [Vim help](doc/github_issues.txt) for details.
