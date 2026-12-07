# Evidence

Place `demo.cast` / `demo.gif` here **after** recording the local run with [asciinema](https://asciinema.org/) (≈75s):

```bash
asciinema rec evidence/demo.cast -c 'bash -c "psql \"$DATABASE_URL\" -f scripts/probe.sql && psql \"$DATABASE_URL\" -f fixes/001_rls.sql && psql \"$DATABASE_URL\" -f scripts/probe.sql && psql \"$DATABASE_URL\" -f tests/access.test.sql"'
# convert to GIF with agg / asciinema-agg if desired
```

No recording is committed yet: this is a synthetic case study, and a real capture will be added only after the sandbox run. Never include real keys, tokens, customer names, or third-party data in a recording.
