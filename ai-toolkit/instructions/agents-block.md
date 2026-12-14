<!-- aisy-toolkit:begin - managed by My AIsy Toolkit; reinstalling asks before changing this block -->
## My AIsy Toolkit

The toolkit manages this section; reinstalling asks before changing it.

This repository uses My AIsy Toolkit: `aisy-*` skills and native agents; their descriptions say what each does. Do not edit them here: reinstalling replaces them. To update, rerun setup (`/aisy-setup-ai`, `$aisy-setup-ai`, or the prompt at https://github.com/charlstown/my-aisy-toolkit).

Optional local observability records skill, tool and subagent activity, never prompts, responses or tool input/output.
- The user decides: never enable, disable or remove it unless asked. If asked, follow https://raw.githubusercontent.com/charlstown/my-aisy-toolkit/main/ai-toolkit/observability/setup-observability.md
- Requires Windows and a Git repository; without Git there is none.
- Data lives in `<git-common-dir>/aisy/observability/` (`git rev-parse --path-format=absolute --git-common-dir`). No `config.local.json` there means it is not set up.
- To check whether it is capturing, use the `Status` action of the setup guide above; it changes nothing.
- Schema and queries: https://github.com/charlstown/my-aisy-toolkit/blob/main/ai-toolkit/observability/README.md
<!-- aisy-toolkit:end -->
