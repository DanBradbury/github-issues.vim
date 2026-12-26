<div align="center">
  <img alt="GitHub Issues for Vim logo" width="120" src="assets/logo.svg" />
  <h1>github-issues.vim</h1>
</div>

<p align="center">
  <a href="https://github.com/DanBradbury/github-issues.vim/actions/workflows/tests.yml" target="_blank"><img src="https://img.shields.io/github/actions/workflow/status/DanBradbury/github-issues.vim/tests.yml?branch=main&amp;event=push&amp;style=flat-square&amp;logo=vim&amp;logoColor=ffffff&amp;label=CI&amp;labelColor=1E40AF&amp;color=347D39" alt="CI status" /></a>
  <a href="https://github.com/DanBradbury/github-issues.vim/actions/workflows/lint.yml" target="_blank"><img src="https://img.shields.io/github/actions/workflow/status/DanBradbury/github-issues.vim/lint.yml?branch=main&amp;event=push&amp;style=flat-square&amp;logo=vim&amp;logoColor=ffffff&amp;label=vinter&amp;labelColor=FAAF3F&amp;color=347D39" alt="vinter lint status" /></a>
  <a href="https://www.vim.org" target="_blank"><img src="https://img.shields.io/badge/Vim-9.2%2B-019733?style=flat-square&amp;logo=vim&amp;logoColor=ffffff" alt="Requires Vim 9.2 or later" /></a>
  <a href="https://github.com/DanBradbury/github-issues.vim/blob/main/LICENSE" target="_blank"><img src="https://img.shields.io/github/license/DanBradbury/github-issues.vim?style=flat-square" alt="License" /></a>
</p>

**github-issues.vim** lets you browse GitHub issues and write new ones in a Markdown buffer. Start in the current checkout or search across repositories accessible to your GitHub CLI account. You can switch the destination mid-draft without losing your work.

![Vim showing a Markdown draft and a confirmation popup with the repository, title, labels and assignee](assets/preview.svg)

## Install

Use Vim 9.2 or later with `+popupwin` and `+job`. Install [GitHub CLI](https://cli.github.com/) and run `gh auth login`.

With [vim-plug](https://github.com/junegunn/vim-plug), add this line to your plugin list and run `:PlugInstall`.

```vim
Plug 'DanBradbury/github-issues.vim'
```

To try a local checkout, run `vim --cmd 'set rtp^=.'` from the plugin directory.

## Create an issue

1. Run `:GithubIssueCreate` to draft in the current checkout. If GitHub CLI cannot resolve it, the repository picker opens. Use `:GithubIssueCreate *` to always pick a repository or `:GithubIssueCreate OWNER/REPO` to target one directly.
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

Change the destination at any time before publishing with `gR` or `:GithubIssueRepo`. The draft keeps its text, labels and assignees. Check that they apply to the new repository before you publish.

Drafts live in memory during the Vim session. Close the split with `:close` and reopen it with `:GithubIssueDrafts`. Save a separate copy before quitting Vim if you need one. Failed submissions leave the draft editable. Success appends the issue URL and locks the submitted draft. Move the cursor onto the URL and press `gx` to open it.

## Search your repositories

Press `R` in the issue list or `gR` in a draft. Type `/` and part of an owner or repository name. Press Enter to apply the filter, then Enter to select or use a numbered shortcut.

Search spans every page returned by [GitHub’s authenticated repository list](https://docs.github.com/en/rest/repos/repos#list-repositories-for-the-authenticated-user), including personal, collaborator and organization repositories visible to the active gh account. You can start filtering while the list loads. Press `r` to refresh. The picker searches repository names. Within a repository, `/` searches the displayed issues.

## Browse before filing

| Command | Destination |
| --- | --- |
| `:GithubIssues` | Current checkout’s open issues, falling back to repository search |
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

Run the headless integration tests and [Vinter](https://github.com/DanBradbury/vinter) from the project root. The suite uses a fake `gh` executable and works offline.

```sh
vim -Nu NONE -n -i NONE -es -V1 -S tests/test.vim
vinter .
```

The picker in `autoload/github_issues/picker.vim` shares its Vim9 design and keybindings with the Actions plugin. Each copy lives under a separate autoload namespace. Keep GitHub commands and page-specific logic in `autoload/github_issues.vim`.

See [Vim help](doc/github_issues.txt) for details.
