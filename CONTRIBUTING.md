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

- `pnpm test` – Builds `dist/` then runs the QUnit suite in Chrome (the test
  bundle imports the addon's built `dist/` output — the script builds first)
- `pnpm test:e2e` – Builds `dist/` then drives the `examples/` apps in Chrome
  via playwright-core (`CHROME_PATH` env var overrides the browser binary)

## Running the test application

- `pnpm start`
- Visit the test application at [http://localhost:4200](http://localhost:4200).

For more information on using ember-cli, visit [https://cli.emberjs.com/release/](https://cli.emberjs.com/release/).
