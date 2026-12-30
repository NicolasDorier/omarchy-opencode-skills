# Omarchy OpenCode Skills

Choose which [OpenCode skills](https://opencode.ai/docs/skills) appear in
the model’s context. Keep rarely used skills available by name without
sending their descriptions on every turn.

For example, hide `omarchy-make-theme` during everyday coding. When you want
to make a theme, mention `@omarchy-make-theme` in your prompt. Your choices
survive Omarchy updates because the original skills stay untouched.

![OpenCode Skills with sample settings for five Omarchy skills](docs/skills.png)

## Get started

You’ll need Omarchy, OpenCode 2 and Python 3. Tested with Omarchy 4.6
and OpenCode 2.6.7.

```sh
omarchy plugin add https://github.com/NicolasDorier/omarchy-opencode-skills.git --enable
python3 ~/.config/omarchy/plugins/nicolasdorier.opencode-skills/integrate.py install
```

Press **Super+Space** and open **OpenCode Skills**. Click a row to cycle
through **Default**, **Hide** and **Show**. To hide a group, filter by skill
ID (for example, `omarchy-make-`) and click **Hide matches**. Choose **Save**
to apply your choices across projects on the next prompt.

**Default** follows the skill author’s setting, including future changes.
**Reset matches** restores that behavior for the filtered list. Hiding a
skill leaves its permissions unchanged.

[Updates, removal and troubleshooting](docs/setup.md) · [MIT license](LICENSE)
