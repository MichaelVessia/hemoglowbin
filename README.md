# hemoglowbin

![A desk key light that glows crimson, with blood that drips down its face](assets/hero.jpg)

Turns an Elgato Key Light Neo on when your camera starts, and off when it stops.

It controls the light over USB, so the light needs no Wi-Fi and no Elgato app. It runs on macOS
(Apple silicon) and NixOS (x86_64). The name is hemoglobin, a glow and a binary, because it is
written in [Blood](https://blood-lang.org).

## Behavior

- **On:** within about a second of any camera starting, in any app.
- **Off:** after every camera has been idle for 3 seconds, so switching cameras does not make the
  light blink.
- **Manual changes stay.** It acts only when a camera starts or stops. When the service itself
  starts, it sets the light to match the camera.
- **Your settings stay.** It never changes brightness or color temperature.
- **Unplugging is fine.** It retries every second until the light is back.

## Install

Add the flake input:

```nix
inputs.hemoglowbin.url = "git+ssh://git@github.com/MichaelVessia/hemoglowbin.git?ref=main";
```

Enable the service in Home Manager, on macOS or Linux:

```nix
imports = [ inputs.hemoglowbin.homeModules.default ];
services.hemoglowbin.enable = true;
```

On NixOS, also import the system module. It lets the logged-in user control the light:

```nix
imports = [ inputs.hemoglowbin.nixosModules.default ];
```

Logs are in `~/Library/Logs/hemoglowbin.log` on macOS, and in
`journalctl --user -u hemoglowbin` on Linux.

## Commands

| Command | Action |
|---|---|
| `hemoglowbin run` | Follow the cameras. The service runs this. |
| `hemoglowbin status` | Print the camera and light state. |
| `hemoglowbin on` | Turn the light on. |
| `hemoglowbin off` | Turn the light off. |

## How it works

It is all Blood. It calls the system APIs directly, and uses the hidapi library for USB.

- **macOS:** CoreMediaIO reports whether a camera is running. This needs no camera permission.
- **Linux:** inotify reports when a `/dev/video*` node opens or closes, then `/proc` shows whether
  a process still holds it. Two checks must agree, because PipeWire opens cameras briefly to probe
  them.
- **Light:** JSON requests in 512-byte USB HID reports. Zameer Manji
  [worked out the protocol](https://zameermanji.com/blog/2026/3/4/elgato-key-light-neo-usb-protocol/).

## Limits

- It controls one Key Light Neo. Other Elgato lights are not supported.
- Linux support is not yet tested with a real camera or light.
- On Linux, it cannot see a camera held by another user's process.
- Blood is pre-alpha, so the flake pins its version.

## Development

```sh
nix develop      # shell with Blood and hidapi
blood test       # remove any `result` symlink first
nix flake check
```

## License

[MIT](LICENSE). Not affiliated with Elgato.
