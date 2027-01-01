# fragua init (idempotency, preserving edits, --force fenced blocks) and fragua bench
status
# sh: mkdir -p proj && printf '# My Repo\n\nIntro\n\n```sh\n## Fragua\necho not a heading\n```\n\n## After\nKeep me.\n' > proj/AGENTS.md
# sh: printf '{"extra":1,"mcpServers":{"other":{"command":"echo","args":["hi"]}}}\n' > proj/.mcp.json
# sh: "$F" init proj | grep -E 'appended|wrote|merged'
# sh: "$F" init proj | grep -E 'unchanged'
# sh: python3 -c 'import json; d=json.load(open("proj/.mcp.json")); print("mcp_keys:", sorted(d.keys()), "servers:", sorted(d["mcpServers"].keys()))'
# sh: python3 -c 's=open("proj/AGENTS.md").read().replace("headless PCB", "EDITED PCB"); open("proj/AGENTS.md","w").write(s)'
# sh: "$F" init proj | grep 'kept'
# sh: "$F" init proj --force | grep 'refreshed'
# sh: grep -c 'Keep me.' proj/AGENTS.md; grep -c 'echo not a heading' proj/AGENTS.md
# sh: mkdir -p suite && printf '# bench: place=auto\noutline 24 16\nfab-rules jlcpcb-2l\npart R1 r_0603\npart R2 r_0603\nnet A R1.1 R2.1\nnet GND R1.2 R2.2\n' > suite/tiny.txt
# sh: "$F" bench suite --seed 42 --budget 10 --json b.json --md b.md --strict >/dev/null; echo bench_exit=$?
# sh: python3 -c 'import json; d=json.load(open("b.json")); r=d["results"][0]; print("bench:", d["meta"]["engine"], d["meta"]["seed"], r["name"], r["auto_placed"], r["routed_nets"], r["nets"], r["drc_errors"])'
# sh: grep -c '| tiny |' b.md

# sh: mkdir -p dirty && printf 'outline 20 10\npart R1 r_0603 x=10 y=5\npart R2 r_0603 x=10 y=5\nnet A R1.1 R2.1\n' > dirty/bad.txt
# sh: "$F" bench dirty --seed 42 --budget 5 --strict >/dev/null 2>&1; echo dirty_strict_exit=$?
