# omp-status

Shows what the agent in each tab is doing, right on the tab — so a tab
you are not looking at still tells you when to come back.

Each tab that runs an agent (omp in a tab, or omp typed at a prompt) gets
a small colored dot at the right edge of the tab:

| Dot | Meaning |
| --- | --- |
| accent | The agent is working |
| warn | The agent is blocked — a question or permission prompt waits for you |
| ok | The agent finished its task |
| bad | The agent's task failed |

The finished and failed dots mean "news you haven't seen yet": they
appear only when the task ended while you were in another tab, and go
away when you open that tab. While you are elsewhere, a finishing task
also shows a toast with the tab's title, so you notice it right away.
When the agent starts its next task, the dot switches back to *working*.

Works the same in the vertical sidebar and the horizontal tab bar.

## Install

```sh
tern plugin link <this folder>
```

To take it out again:

```sh
tern plugin unlink omp-status
```
