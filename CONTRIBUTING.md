# How To Contribute

## Installation

- `git clone <repository-url>`
- `cd ember-octanejs`
- `pnpm install`

## Linting

- `pnpm lint`
- `pnpm lint:fix`

## Building the addon

- `pnpm build`

## Running tests

- `pnpm test` – Builds `dist/` implicitly? No — run `pnpm build` first: the test
  bundle imports the addon's built `dist/` output, so `pnpm test` alone runs
  stale code. Use `pnpm build && pnpm test` after changing `src/`.

## Running the test application

- `pnpm start`
- Visit the test application at [http://localhost:4200](http://localhost:4200).

For more information on using ember-cli, visit [https://cli.emberjs.com/release/](https://cli.emberjs.com/release/).
