# karate-restful-booker-api

![API Tests](https://github.com/fatih/karate-restful-booker-api/actions/workflows/api-tests.yml/badge.svg)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)
![Java 17](https://img.shields.io/badge/Java-17-blue.svg)
![Karate 1.4.1](https://img.shields.io/badge/Karate-1.4.1-orange.svg)

API regression suite for the [restful-booker](https://restful-booker.herokuapp.com) service, written
with the [Karate Framework](https://karatelabs.github.io/karate/).

The suite documents the behaviour of the service as it is today, including the quirks of the public
deployment, and covers the full booking lifecycle (create, read, update, delete) together with the
authentication endpoint, the request validation and the data driven creation flows.

**26 scenarios, no step definitions, no Cucumber, no extra dependencies.**

## Why Karate

- The tests are the specification: readable Gherkin-like feature files with the HTTP request and the
  JSON assertions on the same line, so a reviewer can follow a scenario without opening Java code.
- Data driven testing is built in (`Scenario Outline` with `Examples` tables and JSON test data), no
  extra library needed.
- Assertions are strict and readable (`match response.booking.totalprice == 111`) and fail with the
  expected and the actual value in the report.
- The framework brings the HTTP client, the parallel execution, the HTML report and the JUnit 5
  integration, which keeps the project free of Cucumber glue code and of a home grown test harness.

## Tech stack

| Tool           | Version | Purpose                                          |
|----------------|---------|--------------------------------------------------|
| Java           | 17      | Runtime (required, see below)                     |
| Maven          | 3.8+    | Build                                            |
| Karate         | 1.4.1   | API test framework, HTTP client, assertions      |
| JUnit 5        | 5.10.2  | Test execution and parallel scheduling            |
| GitHub Actions | -       | CI pipeline, two jobs                             |

## Quick start

**Prerequisite: JDK 17.** Karate 1.4.1 bundles GraalJS 22.3.3, which does not start on JDK 21 and
above. Check with `java -version` before running the suite.

```bash
git clone https://github.com/fatih/karate-restful-booker-api.git
cd karate-restful-booker-api

mvn test                       # full suite against the public API (dev)
mvn test -Dtags=@smoke         # only the fast checks
mvn verify                     # what CI runs
```

The HTML report is written to `target/karate-reports/karate-summary.html`.

### Running the update and delete scenarios

The public deployment answers `403 Forbidden` for `PUT /booking/{id}` and `DELETE /booking/{id}`, so
those two scenarios are bound to the `local` environment. A dependency free stand-in for the service
is included in the repository, it needs nothing but Node:

```bash
# terminal 1, starts the service on http://localhost:3002
node tools/local-instance/server.js

# terminal 2, runs the full suite against it
mvn test -Dkarate.env=local
```

The real reference implementation
([mwinteringham/restful-booker](https://github.com/mwinteringham/restful-booker)) can be used instead,
it only has to listen on the same port:

```bash
git clone https://github.com/mwinteringham/restful-booker.git
cd restful-booker && npm install && PORT=3002 npm start
```

## Project structure

```
karate-restful-booker-api/
├── .github/
│   └── workflows/
│       └── api-tests.yml              # CI pipeline (push, PR, nightly, manual)
├── tools/
│   └── local-instance/
│       └── server.js                  # dependency free local service for the @env=local scenarios
├── pom.xml                             # dependencies, surefire, test resources
├── README.md
└── src/
    ├── test/
    │   ├── java/
    │   │   ├── karate-config.js        # environments (dev / qa / local) and global settings
    │   │   ├── data/
    │   │   │   └── booking-payloads.json   # shared test data
    │   │   ├── features/
    │   │   │   ├── auth/
    │   │   │   │   └── auth.feature        # authentication and health endpoint
    │   │   │   └── booking/
    │   │   │       ├── booking-e2e.feature        # create / read / update / delete lifecycle
    │   │   │       ├── booking-validation.feature  # payload validation and API defects
    │   │   │       └── booking-data-driven.feature # table and file driven data
    │   │   ├── helpers/
    │   │   │   ├── create-token.feature    # reusable, cached token helper
    │   │   │   └── create-booking.feature  # reusable booking factory
    │   │   └── runners/
    │   │       └── TestRunner.java      # JUnit 5 entry point, env and tag support
    │   └── resources/
    │       ├── junit-platform.properties  # parallel execution settings
    │       └── logback-test.xml            # readable console output
    └── (main/java is intentionally empty, this is an API only project)
```

Everything lives under `src/test/java` next to the Java code, so the feature files, the test data and
the runner are always close together. The `pom.xml` registers `src/test/java` as an additional test
resource directory, which puts the `.feature`, `.js` and `.json` files on the test classpath.

## Test coverage

| Feature                          | Scenarios | What it covers                                                              |
|----------------------------------|-----------|-----------------------------------------------------------------------------|
| `auth/auth.feature`              | 5         | health endpoint, token creation, wrong and empty credentials, open reads   |
| `booking/booking-e2e.feature`    | 5         | create and read back, payload templates, id collection, update, delete     |
| `booking/booking-validation.feature` | 12   | mandatory fields, unknown id, token protection, API defects                 |
| `booking/booking-data-driven.feature` | 6    | creation from the JSON data file and from an inline Examples table         |

Two of the scenarios are bound to the `local` environment and two to the public deployment, so both
runs cover 26 scenarios.

## Environments

`karate-config.js` holds the environment configuration and is picked up automatically by Karate. The
environment is selected with the `karate.env` system property and defaults to `dev`.

| Setting         | dev                                     | qa                                      | local                                 |
|-----------------|-----------------------------------------|-----------------------------------------|---------------------------------------|
| `baseUrl`       | `https://restful-booker.herokuapp.com` | `https://restful-booker.herokuapp.com` | `http://localhost:3002`               |
| `adminUser`     | `admin`                                 | `admin`                                 | `admin`                               |
| `adminPassword` | `password123`                           | `password123`                           | `password123`                         |

```bash
mvn test -Dkarate.env=qa
mvn test -Dkarate.env=local
mvn test -Dkarate.env=qa -DbaseUrl=https://another-instance.example.com
```

`baseUrl`, `adminUser` and `adminPassword` can be overridden on the command line with
`-D<key>=<value>`. The credentials can also be passed as the environment variables
`RESTFUL_BOOKER_USER` and `RESTFUL_BOOKER_PASSWORD`, which keeps them out of the shell history and
out of the CI logs.

The environment name is also what the value based tags are matched against, `@env=local` scenarios
only run when `karate.env=local` is set and `@envnot=local` scenarios only run when it is not.

### Tags

| Tag            | Meaning                                                       |
|----------------|---------------------------------------------------------------|
| `@smoke`       | fast checks that must always pass                             |
| `@positive`    | happy path scenarios                                          |
| `@negative`    | error handling and validation scenarios                       |
| `@mutating`    | scenarios that change a booking                               |
| `@quarantine`  | scenarios that document a defect of the API, not a requirement |
| `@e2e`         | multi step booking lifecycle                                  |
| `@data-driven` | scenarios driven by a data table or the JSON data file        |
| `@env=local`   | scenario only runs against the local environment              |
| `@envnot=local`| scenario only runs against the public deployment              |

```bash
mvn test -Dtags=@smoke
mvn test -Dtags=@smoke,@negative
mvn test -Dkarate.env=local -Dtags=@mutating
```

## Reusable helpers

The two helper feature files live in `src/test/java/helpers` and are therefore *not* picked up by the
test runner. They are executed on demand from the features.

**`create-token.feature`** obtains an access token and is called with `callonce`, which caches the
result for the lifetime of the JVM. The authentication endpoint is hit exactly once per test run
instead of once per scenario:

```gherkin
Background:
  * def auth = callonce read('classpath:helpers/create-token.feature')
  * def token = auth.token
```

**`create-booking.feature`** creates a booking and returns the new id. It is called with `call`, so
every scenario gets its own booking and the scenarios stay independent of each other:

```gherkin
Background:
  * def created = call read('classpath:helpers/create-booking.feature')
  * def bookingId = created.bookingId
```

Both helpers read their input from `data/booking-payloads.json`, which keeps the test data in one
place and out of the feature files.

## Test data

`data/booking-payloads.json` holds the shared payloads. Each entry is a complete booking body:

| Key                    | Purpose                                               |
|------------------------|-------------------------------------------------------|
| `valid`                | valid booking, used by the helper                     |
| `validPremium`         | valid booking with a high price                       |
| `validLongStay`        | valid booking with a long stay                        |
| `missingFirstName`     | required field missing                                |
| `missingLastName`      | required field missing                                |
| `nullFirstName`        | required field explicitly null                        |
| `missingBookingDates`  | required field missing                                |
| `bookingDatesAsArray`  | wrong type for the dates                              |
| `invalidCheckinDate`   | date that the API silently rewrites                   |
| `invalidCheckoutDate`  | impossible date that the API stores as garbage        |
| `negativeTotalPrice`   | negative price that the API accepts                   |
| `checkoutBeforeCheckin`| checkout earlier than checkin that the API accepts    |
| `emptyPayload`         | empty json object                                     |

`booking-data-driven.feature` reads the same file, so a payload only has to be changed in one place
to affect the helper and the data driven scenarios. Values that come from an `Examples` table are
always strings, the scenario background converts them once, because the API expects real numbers and
booleans:

```gherkin
* def expectedTotalPrice = +totalprice
* def expectedDepositPaid = depositpaid == 'true'
```

## Reports

Karate writes an HTML report and a machine readable result file per feature to
`target/karate-reports/`. The CI workflow uploads them as build artifacts, so a failed run can be
inspected without re-running the suite.

## CI

`.github/workflows/api-tests.yml` runs on every push and pull request, once a night against the
public instance to catch regressions, and on demand from the Actions tab (environment and tag
filter). The workflow installs JDK 17, caches the Maven dependencies and uploads the reports.

It has two jobs:

- **api-tests** runs the suite against the public deployment, the environment and an optional tag
  filter can be chosen when the workflow is started manually.
- **local-instance-tests** starts the bundled local service and runs the suite against it, which is
  the only way to cover `PUT /booking/{id}` and `DELETE /booking/{id}` end to end.

The workflow only needs the `contents: read` permission.

## Known API behaviour

The public deployment does not behave the way the API documentation suggests. The suite asserts the
behaviour that exists today and comments the gaps, so a future change shows up as a failing test:

- **`Accept` header is mandatory for writes.** A `POST /booking` without `Accept: application/json`
  (or `*/*`) is answered with `418 I'm a Teapot`. The header is therefore configured globally in
  `karate-config.js`.
- **Invalid credentials return `200`, not `401`.** The body carries `{"reason":"Bad credentials"}`.
- **Invalid payloads return `500`, not `400`.** A missing or null `firstname` and a `bookingdates`
  array produce `500 Internal Server Error` instead of a validation error with details.
- **`PUT` and `DELETE` are disabled.** They always answer `403 Forbidden`, with or without a token.
  The `@mutating` scenarios are therefore tagged `@env=local` and run against the local instance.
- **The read endpoints are not protected.** `GET /booking` and `GET /booking/{id}` answer without a
  token, and they answer the same way with an invalid token. The authentication coverage documents
  that behaviour, it does not pretend that it is protected.
- **Invalid dates are silently coerced.** `01-01-2024` becomes `2024-01-01` and `2024-13-45` becomes
  `0NaN-aN-aN`. Negative prices and a checkout before the checkin are stored as sent. These cases are
  tagged `@quarantine` because they are product bugs, not requirements.
- **`bookingdates` is an object, not an array.** The response of `GET /booking/{id}` contains
  `{"checkin": ..., "checkout": ...}`, sending it as an array fails with `500`.

## Design notes

- **No Cucumber.** Karate has its own parser and execution model, adding Cucumber would only mean
  more glue code.
- **Global state lives in `karate-config.js`.** Base url, credentials and timeouts are set once
  there, the feature files only contain the behaviour under test.
- **`callonce` for the token, `call` for the booking.** The token is valid for the whole run and is
  fetched once, a booking is test data and every scenario needs its own.
- **Environment specific behaviour is tagged, not skipped in code.** `@env=local` and `@envnot=local`
  select the scenarios that belong to an instance, a scenario never fails because a deployment
  cannot do something.
- **Parallelism is bounded by design.** Different feature files run concurrently, the scenarios inside
  one feature file run on the same thread. Karate collects the results of a feature in a single list,
  so the scenarios of the same feature must not run in parallel.
- **Assertions are on behaviour, not on implementation.** The tests assert status codes, response
  shapes and the values that were actually stored, they do not assert on internal fields that the API
  may rename.
