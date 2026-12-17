# eval-notify

A small bash wrapper for desktop notifications when an evaluation run finishes. It reads a flat JSON config, sends a notification when a notifier is available, and writes a timestamped line to a fallback log otherwise.

```sh
bin/eval-done --status success --label "nightly eval" --config config/eval-notify.json
```

Requires bash and standard Unix tools. See `config/eval-notify.json` for the available settings.
