# WakaTime and Wakapi

Run `./dotfiles.sh wakatime` after creating the private
`wakatime/.wakatime.cfg` file with mode `0600`. Stow links it to
`~/.wakatime.cfg`. The file is Git-ignored because it contains API keys.

Keep the existing WakaTime plugin key in `[settings]`. Append the following
section with the key from Wakapi's **Settings → API Keys** to send new
heartbeats to both services.

```ini
[api_urls]
.* = https://webapi.tom-mendy.com/api|YOUR_WAKAPI_KEY
```

## Dev containers

With the WakaTime extension installed locally, add the following to VS Code's
local user settings and reload the window. The extension runs on the host and
uses the Stow-linked configuration across workspaces.

```json
{
  "remote.extensionKind": {
    "WakaTime.vscode-wakatime": ["ui"]
  }
}
```

For WakaTime CLI or editors running inside a trusted local dev container,
bind-mount the file read-only at the container user's home directory.
For a dev container with user `node`, add this entry to `mounts`.

```json
"source=${localEnv:HOME}/.wakatime.cfg,target=/home/node/.wakatime.cfg,type=bind,readonly"
```

The container user needs read access to the file, typically via Dev
Containers' Linux UID synchronization.
