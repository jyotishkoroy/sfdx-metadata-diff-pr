# Contributing

Thanks for considering a contribution.

## Ways to contribute
- Bug reports (include reproduction steps + org type + API version)
- Documentation improvements
- UX polish / accessibility fixes
- New scanners for additional metadata families
- Test coverage improvements

## Development setup

### Prereqs
- Salesforce CLI (`sf`)
- Node.js LTS (for LWC lint/unit tests)

### Install dependencies
```bash
npm ci
```

### LWC unit tests
```bash
npm test
```

### Lint
```bash
npm run lint
```

## Pull request process
1. Keep PRs focused; describe user impact.
2. Add/adjust tests for any logic changes.
3. Ensure `npm test` and `npm run lint` pass.
4. Update docs if behavior changes.

## Code style
- Apex: small methods, explicit error handling, no “magic strings”
- LWC: SLDS first, minimal custom CSS, accessibility labels

## License
By contributing, you agree that your contributions will be licensed under Apache-2.0.
