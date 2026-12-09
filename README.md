# omp-status

Shows the status of each agent pane as a colored dot on its tab — in the
vertical sidebar and the horizontal tab bar alike, so a tab you are not
looking at still says what its agent is doing:

| Dot | Meaning |
| --- | --- |
| accent | Running — the agent is working |
| warn | Blocked — a question or approval prompt waits for you |
| ok | Finished — the last turn ended, **until you focus that tab** |
| bad | Failed — the last turn failed, until you focus that tab |

A finish that lands while its tab is not the active one also toasts the
tab's title. The next turn replaces the mark with *running* again.

Any pane Tern tracks as an agent is covered: agent blocks and shells
running `omp` typed at the prompt. No polling, nothing parsed, no host
half: running and waiting are plain CSS over the `data-st` attribute Tern
already keeps on each tab icon, while a finished turn (a tab alert the
icon does not carry) is a rule for the pane's tab row, added by the
`agent_finished` event and dropped when you view the tab. Unseen results
persist in the plugin's `tern.kv`, so a reload does not relight them.

`tern.chrome.tab_title` is not used: it never reaches the vertical
sidebar, and title text carries no state.

## Install

```sh
tern plugin link <this folder>
```

Every window keeps its own dots. Tab names and titles are untouched; the
only layout change is 24 px of right padding on tab rows, so the dot
clears the label.
