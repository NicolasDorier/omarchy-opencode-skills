# Managing OpenCode Skills

The [installer](../integrate.py) links the OpenCode server plugin and the
launcher entry to the Omarchy plugin directory. It refuses to overwrite
unrelated files. Keep that directory in place while the plugin is installed.

## Update

```sh
omarchy plugin update nicolasdorier.opencode-skills
```

## Uninstall

Remove the links before removing the plugin:

```sh
python3 ~/.config/omarchy/plugins/nicolasdorier.opencode-skills/integrate.py uninstall
omarchy plugin remove nicolasdorier.opencode-skills
```

Your choices remain in `~/.config/opencode/skill-discovery.json` for a future
install. Delete that file if you also want to forget them.

## Troubleshooting

- **Missing launcher entry:** Run the install command again. To open the
  panel directly, run `omarchy-shell shell summon nicolasdorier.opencode-skills`.
- **Missing skill:** The panel lists global skills. Project-only skills can
  be absent. An override applies to the same ID in every project. OpenCode
  requires a description for automatic discovery.
- **Changes have no effect:** Check that `opencode api plugin.list` shows
  `nicolasdorier.skill-discovery` as active. Try `/reload` in OpenCode, then
  send a new prompt. Existing conversation history stays intact.

## Development

Run these checks from the repository root:

```sh
python3 -m unittest discover -s tests
omarchy plugin validate "$PWD"
desktop-file-validate opencode-skills.desktop
```
