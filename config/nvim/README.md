# nvim

## Keybinds

The leader key is Space.

### Editing

| Key     | Action                              |
| ------- | ----------------------------------- |
| `<C-a>` | select all (normal, insert, visual) |

### Find

| Key          | Action                                                                 |
| ------------ | ---------------------------------------------------------------------- |
| `<leader>ff` | files                                                                  |
| `<leader>/`  | grep                                                                   |
| `<leader>fb` | buffers                                                                |
| `<leader>fr` | recent files                                                           |
| `<leader>ss` | functions in the current file (LSP), or headings in markdown and typst |
| `<M-i>`      | toggle gitignored files (in picker)                                    |

### Files and git

| Key          | Action                                                        |
| ------------ | ------------------------------------------------------------- |
| `<leader>e`  | oil: open the parent directory (`-` goes up, `g?` shows help) |
| `<leader>gg` | lazygit                                                       |

### Buffers

| Key          | Action                                |
| ------------ | ------------------------------------- |
| `<leader>bd` | delete the buffer                     |
| `<leader>bo` | delete the other buffers              |
| `<leader>ba` | delete all buffers                    |
| `[b` `]b`    | previous / next buffer (nvim default) |

### Code

| Key                                    | Action                                                                               |
| -------------------------------------- | ------------------------------------------------------------------------------------ |
| `gd`                                   | definition (LSP buffers)                                                             |
| `<leader>cf`                           | format (normal, visual)                                                              |
| `<leader>cx`                           | jump to the context line pinned at the top                                           |
| `K` `grr` `gri` `grt` `grn` `gra` `gO` | hover, references, implementation, type, rename, code action, symbols (nvim default) |

### Completion (insert mode)

| Key               | Action                 |
| ----------------- | ---------------------- |
| `<Tab>` `<S-Tab>` | next / previous item   |
| `<C-y>`           | accept                 |
| `<C-e>`           | hide                   |
| `<M-i>`           | toggle auto completion |
| `<C-c>`           | same as `<Esc>`        |

### Text objects (tree-sitter)

| Key                       | Action                                          |
| ------------------------- | ----------------------------------------------- |
| `af` `if`                 | function (outer / inner)                        |
| `ac` `ic`                 | class or type                                   |
| `aa` `ia`                 | parameter                                       |
| `al` `il`                 | loop                                            |
| `ai` `ii`                 | conditional                                     |
| `]f` `[f` `]F` `[F`       | next / previous function start / end            |
| `]a` `[a`                 | next / previous parameter                       |
| `]l` `[l`                 | next / previous loop                            |
| `<leader>sa` `<leader>sA` | swap the parameter with the next / previous one |

### Folds (nvim default)

| Key       | Action                           |
| --------- | -------------------------------- |
| `za`      | toggle the fold under the cursor |
| `zc` `zo` | close / open                     |
| `zM` `zR` | close / open all                 |
