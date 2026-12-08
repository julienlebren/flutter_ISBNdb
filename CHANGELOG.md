## Unreleased

- Aligned the bundled OpenAPI snapshot and documentation with ISBNdb API 2.9.3, which adds `relation` to `other_isbns` entries and allows a null `binding`.
- Aligned the bundled OpenAPI snapshot and documentation with ISBNdb API 2.9.2, including the deprecation of form-encoded `POST /books` requests, documented `Book.binding` values, and the corrected count of up to four genre labels.

## 2.7.0 - 2026-11-19

- Added nullable `Book.genres` for ISBNdb's genre labels, preserving their relevance order. Missing or null values remain supported; read `genres` directly on the book while the existing 24-field callbacks remain compatible.
- Aligned the bundled OpenAPI snapshot and documentation with ISBNdb API 2.9.1.
- Clarified language filter documentation: ISBNdb accepts ISO 639-3 codes and also normalizes two-letter codes and full language names.

## 2.6.0 - 2026-11-16

- Aligned the bundled OpenAPI snapshot and documentation with ISBNdb API 2.9.0.
- Fixed update-feed decoding when the API omits `page`. The deprecated `UpdatedBookFeed.page` defaults to `1` for missing or null values; legacy responses and the four-field callbacks remain supported.
- Stopped sending `page` to `/feeds/books/updates`. The deprecated `getUpdatedBookFeed` parameter remains ignored with a cursor; without one, only `1` is accepted and other values throw `ArgumentError` before a request. Use `cursor` to fetch following pages.
- Added `Book.thema`, typed Thema models, and `getThemaCodes`, `getThema`, and `getBooksByThema` to browse classification codes and books. Existing `Book.when`, `maybeWhen`, and `whenOrNull` callbacks remain compatible; read `thema` directly on the book.
- Added a `thema` filter to `getBooks` and a new `searchBooks` method for field-level book searches, including Thema-only queries.
- Updated subject deprecation guidance to point to Thema.
- Refreshed the bundled OpenAPI snapshot and documentation for ISBNdb API 2.8.4.1, which adds versioning guidance and an upstream changelog without changing the API contract.

## 2.5.0 - 2026-11-02

- Aligned the bundled OpenAPI snapshot and documentation with ISBNdb API 2.8.4.
- Added nullable `KeyDetails.bulkLimit` for the maximum ISBN batch size reported by `/key`; older responses without it remain supported. Preserved the three-field `when`, `maybeWhen`, and `whenOrNull` callbacks.
- Added optional `ISBNdbException.code` to distinguish HTTP 429 reasons (`rate_limited` and `quota_exceeded`), while preserving unknown future codes and legacy error handling.
- Updated the OpenAPI snapshot and feed pagination documentation after ISBNdb postponed the rejection of `page` values other than `1` to November 7, 2026 at 00:00 UTC (01:00 in Paris).

## 2.4.0 - 2026-10-24

- Refreshed the ISBNdb OpenAPI 2.8.3 snapshot and documentation for updated-book statuses and the feed pagination deadline.
- Added `UpdatedBook.status` and `UpdatedBookStatus`: `newBook` maps to the API value `new`, and `updated` maps to `updated`. Older responses without a status and unrecognized future values use `unknown`, which is also the constructor default.
- Preserved the two-field `UpdatedBook.when`, `maybeWhen`, and `whenOrNull` callbacks; access the new status directly on the entry.
- Documented the end of offset pagination for the updated-books feed: from November 6, 2026 at 00:00 UTC (01:00 in Paris), `page` values other than `1` return HTTP 400. Use `next` cursors to fetch following pages.

## 2.3.0 - 2026-10-19

- Aligned the bundled API contract and documentation with ISBNdb OpenAPI 2.8.3.
- Deprecated `getSubject`, `getSubjects`, `Book.subjects`, and `BookColumn.subjects` ahead of their removal by ISBNdb; existing calls and response parsing remain supported.
- Updated pagination documentation for the end of the legacy allowance: search and detail endpoints reject `pageSize` above 100; the updated-books feed retains its separate limit of 1,000.
- Updated cover image and language documentation.

## 2.2.0 - 2026-10-08

- Aligned the API contract with ISBNdb OpenAPI 2.8.1.
- Added optional `cursor` to `getUpdatedBookFeed` and nullable `UpdatedBookFeed.next` for cursor pagination. Offset pagination remains supported.
- Updated feed plan requirements and language documentation.
- Preserved the four-field `UpdatedBookFeed.when`, `maybeWhen`, and `whenOrNull` callbacks; access the new cursor through `feed.next`.

## 2.1.0 - 2026-09-25

- Aligned the bundled API contract and documentation with ISBNdb OpenAPI 2.8.0.
- Added `Book.editionNumber` and the currency-aware `Book.listPrice` model.
- Deprecated `Book.edition`, `Book.msrp`, and `Book.excerpt` in line with ISBNdb while keeping them for backwards compatibility.
- Migration: Freezed-generated `when` and `maybeWhen` callbacks for `Book` now receive `editionNumber` and `listPrice`.
- Added per-key quota details to `PlanLimit`: `keyTotal`, `keySpent`, `keyLeft`, and `limitedBy`.
- Kept decoding compatible with older `/key` responses and unknown future `limited_by` values.
- Migration: Freezed-generated `when` and `maybeWhen` callbacks for `PlanLimit` now receive the four newly added fields.
- Aligned the bundled API contract and documentation with ISBNdb OpenAPI 2.7.5.
- Documented the new `pageSize` limit of 100 for search and detail endpoints. Existing subscriptions retain the previous limit of 1,000 until October 10, 2026; the updated-books feed remains limited to 1,000.
- Improved API drift diagnostics to distinguish version metadata, structural contract changes, and behavioral descriptions, and to include the resulting report in automated issues.

## 2.0.0 - 2026-09-02

- Aligned the bundled API contract and documentation with ISBNdb OpenAPI 2.7.2.
- Added the current subscription plan name to `KeyDetails`.
- Added pagination metadata to `BookQueryResult` for text-search responses.
- Added support for the current `errorMessage` error field while preserving legacy error payloads.
- Added support for partial publication dates: `YYYY` maps to January 1st and `YYYY-MM` maps to the first day of that month.
- Migration: Freezed-generated `when` and `maybeWhen` callbacks for `KeyDetails` and `BookQueryResult` now receive the newly added fields. Update callbacks that destructure these models.

## 1.0.4 - 2026-04-20

- Added support for ISBNdb's `publishedFrom` and `publishedTo` filters on book search and detail endpoints.
- Refreshed the bundled OpenAPI snapshot and API documentation to match the live API contract.
- Expanded contract and request tests to catch this kind of API drift earlier.

## 1.0.3 - 2026-03-31

- ISBNdb changed the updated-books feed endpoint from `/feeds/books/updated-isbns` to `/feeds/books/updates`; `getUpdatedBookFeed()` now follows the new path.
- The feed response may no longer include `total`; `UpdatedBookFeed.total` is now nullable.
- Refreshed the bundled OpenAPI snapshot and API docs, and updated contract/tests to catch this type of drift earlier.
- Migration note: if your app used `feed.total` as non-null, handle the nullable value (for example `feed.total ?? 0`).

## 1.0.2 - 2026-03-28

- Added support for ISBNdb's new `/feeds/books/updated-isbns` endpoint.
- You can now fetch the recent ISBN update feed, including each book's `isbn13`, `updated_at` timestamp, and pagination metadata.
- Refreshed the bundled API snapshot and package documentation to match the latest ISBNdb contract.

## 1.0.1 - 2026-03-17

- Aligned the client with the current ISBNdb API contract (notably `pageSize`, `shouldMatchAll`, and `column` for book search).
- Added/updated optional query support on details endpoints (`language`, and pagination for subject details) to match the live API behavior.
- Expanded contract and live smoke tests to cover these API changes and prevent silent regressions.
- Improved API drift monitoring in CI with clearer diagnostics and automatic issue creation/updates.

## 1.0.0 - 2026-03-05

- Unify API failures under ISBNdbException (41dfb37)
- Align books endpoints with official API behavior (df9437c)
- Support `oneOf` response parsing across models (1f579d7)
- Expand error handling coverage and API message extraction (165b172)
- Add `/key` and `/stats` endpoints (2fe17df)

## 0.5.1 - 2026-03-04

- Add local release helper script (1eaad1e)
- Upgrade Dart/Flutter dependencies in lockfile (6354396)
- Run live API workflow on pushes to main (ef11a54)
- Harden API client tests and add CI/live workflows (f34f44e)
- Fix JSON decoding and list parsing for ISBN batch endpoint (7dfdc34)

## 0.5.0

- Added a converter for `dewey_decimal` since ISBNdb can return either string or array of dynamic

## 0.4.0

- Updated freezed to 3.0.0: if you are also using freezed in your project, it may be a breaking change
  Please check https://github.com/rrousselGit/freezed/blob/master/packages/freezed/migration_guide.md
- Removed depedency to universal_io

## 0.3.2

- Updated packages to last versions

## 0.3.1

- Updated packages to last versions

## 0.3.0

- Back to extensions for var `isEmpty` to avoid freezed errors when generating main class

## 0.2.8

- Moved `isEmpty` to main class instead of extension to avoid documentation boilerplate
- Made DateConveter and MsrpConveter private and protected

## 0.2.7

- Added flutter_lints and fixed warnings

## 0.2.6

- Reorganization of code with only one freezed file

## 0.2.5

- Updated packages to last versions

## 0.2.4

- Added nullable String for the list of authors (sometimes ISBNdb returns a null value inside the array)
- Added uppercase to the date because sometimes ISBNdb returns a date with lowercase "t" and "z" which fail the parsing

## 0.2.3

- Fixed small issues

## 0.2.2

- Completed documentation

## 0.2.1

- Added documentation for most of API

## 0.2.0

- Now supports Flutter web by replacing dart:io with universal_io package

## 0.1.0+6

- Changed reponse body from Dio to bytes to handle better special chars decoding 

## 0.1.0+5

- msrp can be either a double or a String in the API... needed to handle both cases in MsrpConverter

## 0.1.0+4

- Updated book.g.dart class to conform to new MsrpConverter

## 0.1.0+3

- Fixed an issue in MsrpConverter

## 0.1.0+2

- Preview screenshot updated

## 0.1.0+1

- Fixed small isue in example

## 0.1.0

- Initial release
