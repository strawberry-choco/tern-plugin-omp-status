# omp-status

Shows what the agent or terminal command in each tab is doing, right on the
tab — so a tab you are not looking at still tells you when to come back.

Each tab that runs an agent (omp in a tab, or omp typed at a prompt) or a
terminal shell gets a small colored dot at the right edge of the tab:

| Dot | Meaning |
| --- | --- |
| Blue | Agent working or command running |
| Amber | Agent blocked — a question or permission prompt waits for you |
| Green | Agent turn or command finished |
| Red | Agent turn or command failed |

The green and red dots mean "news you haven't seen yet": they appear only
when the turn or command ended while you were in another tab, and go away
when you open that tab. While you are elsewhere, a finishing agent turn
(or a terminal command that ran for at least 3 s) also shows a toast with
the tab's title, so you notice it right away. When the next turn or command
starts, the dot switches back to blue.

Works the same in the vertical sidebar and the horizontal tab bar.

## Install

```sh
tern plugin link <this folder>
```

To take it out again:

```sh
tern plugin unlink omp-status
```
