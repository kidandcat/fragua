# Security

Fragua runs entirely locally as a native CLI, a stdio MCP JSON-RPC 2.0 server, and a macOS Metal desktop application. It does not open network listening sockets, phone home, or invoke external EDA binaries.

## Reporting a vulnerability

If you think you've found something exploitable, please **don't**
open a public issue. Instead, email `kidandcat@gmail.com` with:

- A description of the issue.
- Steps to reproduce.
- The git rev (`git rev-parse HEAD`) and platform.

We'll acknowledge within a few days. For non-critical issues a
public issue is fine.

## What we worry about

- Crafted `.fragua` project files or DSL scripts causing out-of-bounds memory access, crashes, or arbitrary file writes outside the requested output path.
- Malformed JSON-RPC 2.0 requests on stdio causing undefined behaviour or memory leaks.

## What we don't worry about

- Anyone with shell access to the machine running Fragua. They already control the local environment.
- Compute amplification (DoS) from deliberately huge boards or scripts on the local machine.
