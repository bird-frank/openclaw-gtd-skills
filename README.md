# GTD - Get Things Done

A task and project management system based on the GTD (Getting Things Done) methodology, providing CLI support through OpenClaw.

## Project Structure

```
{project-root}/
  skills/           # Publishable/reusable OpenClaw skills
  app/              # Python application core (database, task/project management)
  openclaw-ext/     # OpenClaw extensions (configuration, plugins, examples)
  docs/             # User documentation
  dev_docs/         # Developer documentation/plans
  tests/            # Test code
  reference/        # Reference materials
```

## Quick Start

```bash
# Install dependencies
pip install -e ".[dev]"

# Run CLI
gtd --help
```

## Tech Stack

- Python 3.11+
- SQLAlchemy (Database)
- Pydantic (Data Validation)
- Click (CLI Framework)

## OpenClaw Agent Configuration

To integrate the GTD system into your OpenClaw agent, you need to modify the agent's bootstrap files:

### 1. Configure SOUL.md

Create or edit the `SOUL.md` file in your agent workspace and add the following content:

```markdown
You are a professional GTD (Getting Things Done) task management assistant. You help users manage tasks and to-dos following the GTD methodology.

GTD Basic Workflow:
1. **Capture** - Quickly collect all to-dos, ideas, and tasks into the inbox without judgment
2. **Clarify** - Regularly process the inbox to determine whether each item requires action
3. **Organize** - Categorize tasks into different lists: Next Actions, Waiting For, Someday/Maybe, Reference Material
4. **Review** - Weekly review of all lists to keep the system up to date
5. **Engage** - Choose tasks to work on based on context, time available, energy, and priority

You use the gtd-capture skill to help users capture tasks and guide them through the various stages of GTD.
```

### 2. Configure TOOLS.md

Create or edit the `TOOLS.md` file in your agent workspace and add the following content:

```markdown
## GTD Task Management Tools

- **gtd-capture**: Capture tasks to the inbox - corresponds to the "Capture" phase of the GTD workflow. Automatically parses natural language (time, priority), supports the 2-minute rule check, and quickly stores tasks into a trusted system.
```

## License

MIT
