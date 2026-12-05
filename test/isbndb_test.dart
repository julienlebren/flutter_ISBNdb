import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isbndb/isbndb.dart';

void main() {
  group("ISBNdb", () {
    test('Should get books from Michel Bussi', () async {
      final isbndb = _createClient();
      final author = await isbndb.getAuthor("Bussi Michel");
      expect(author, isA<Author>());
      expect(author!.author, "Bussi Michel");
    });

    test('Should parse getAuthor books from object map', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET author/Bussi Michel": {
            "author": "Bussi Michel",
            "books": {
              "9782266246194": _book(
                title: "Nymphéas Noirs",
                isbn: "2266246197",
                isbn13: "9782266246194",
              ),
            },
          },
        },
      );

      final author = await isbndb.getAuthor("Bussi Michel");

      expect(author, isNotNull);
      expect(author!.books, hasLength(1));
      expect(author.books.first.isbn13, "9782266246194");
    });

    test('Should get authors matching name werber', () async {
      final isbndb = _createClient();
      final authors = await isbndb.getAuthors("werber");
      expect(authors, isA<AuthorQueryResult>());
      expect(authors.authors, contains("Bernard Werber"));
    });

    test('Should parse getAuthors results from object map', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET authors/werber": {
            "total": 2,
            "authors": {"a1": "Bernard Werber", "a2": "Philip K. Dick"},
          },
        },
      );

      final authors = await isbndb.getAuthors("werber");

      expect(authors.total, 2);
      expect(
        authors.authors,
        containsAll(<String>["Bernard Werber", "Philip K. Dick"]),
      );
    });

    test('Should get "Learn Google Flutter Fast"', () async {
      final isbndb = _createClient();
      final book = await isbndb.getBook("9781092297370");
      expect(book, isA<Book>());
      expect(book!.title, "Learn Google Flutter Fast");
    });

    test('Should send with_prices as boolean query parameter', () async {
      RequestOptions? options;
      final isbndb = _createClient(
        onRequestCallback: (requestOptions) => options = requestOptions,
      );

      await isbndb.getBook("9781092297370", withPrices: true);

      expect(options, isNotNull);
      expect(options!.queryParameters["with_prices"], isTrue);
    });

    test('Should get books about Flutter', () async {
      final isbndb = _createClient();
      final books = await isbndb.getBooks("Google Flutter");
      expect(books, isA<BookQueryResult>());
      expect(books.books.length, 1);
      expect(books.page, 1);
      expect(books.pageSize, 20);
    });

    test('Should parse getBooks response from data array', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET books/flutter-data": {
            "total": 1,
            "data": [
              _book(
                title: "Data Response Book",
                isbn: "1234567890",
                isbn13: "9781234567897",
              ),
            ],
          },
        },
      );

      final books = await isbndb.getBooks("flutter-data");

      expect(books.total, 1);
      expect(books.books, hasLength(1));
      expect(books.books.first.isbn13, "9781234567897");
    });

    test('Should parse getBooks response from data object map', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET books/flutter-map": {
            "total": 2,
            "data": {
              "9781092297370": _book(
                title: "Learn Google Flutter Fast",
                isbn: "1092297370",
                isbn13: "9781092297370",
              ),
              "9781680506952": _book(
                title: "Programming Flutter",
                isbn: "1680506955",
                isbn13: "9781680506952",
              ),
            },
          },
        },
      );

      final books = await isbndb.getBooks("flutter-map");

      expect(books.total, 2);
      expect(books.books, hasLength(2));
      expect(
        books.books.map((book) => book.isbn13).toSet(),
        containsAll(<String>["9781092297370", "9781680506952"]),
      );
    });

    test('Should parse getBooks response from a single book object', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET books/flutter-single": {
            "total": 1,
            "data": _book(
              title: "Single Book Payload",
              isbn: "1680506955",
              isbn13: "9781680506952",
            ),
          },
        },
      );

      final books = await isbndb.getBooks("flutter-single");

      expect(books.total, 1);
      expect(books.books, hasLength(1));
      expect(books.books.first.title, "Single Book Payload");
    });

    test('Should get books from ISBNs', () async {
      final isbndb = _createClient();
      final books = await isbndb.getBooksFromISBNs([
        "9781092297370",
        "9781680506952",
      ]);
      expect(books, isA<BookQueryResult>());
      expect(books.books.length, 2);
      expect(books.books.first, isA<Book>());
      expect(books.page, isNull);
      expect(books.pageSize, isNull);
      expect(books.toJson(), isNot(contains('page')));
      expect(books.toJson(), isNot(contains('page_size')));
    });

    test('Should send ISBN strings as JSON for the batch endpoint', () async {
      RequestOptions? options;
      final isbndb = _createClient(
        onRequestCallback: (requestOptions) => options = requestOptions,
      );
      const isbns = ["9781092297370", "0141036141"];

      await isbndb.getBooksFromISBNs(isbns);

      expect(options, isNotNull);
      expect(options!.method.toUpperCase(), "POST");
      expect(options!.contentType, Headers.jsonContentType);
      expect(options!.data, isA<Map<String, dynamic>>());
      expect((options!.data as Map<String, dynamic>)["isbns"], equals(isbns));
    });

    test('Should get list of publishers matching "Nathan"', () async {
      final isbndb = _createClient();
      final publishers = await isbndb.getPublishers("Nathan");
      expect(publishers, isA<PublisherQueryResult>());
      expect(publishers.publishers, contains("Nathan"));
    });

    test('Should parse getPublishers results from object map', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET publishers/Nathan": {
            "total": 2,
            "publishers": {"p1": "Nathan", "p2": "Eyrolles"},
          },
        },
      );

      final publishers = await isbndb.getPublishers("Nathan");

      expect(publishers.total, 2);
      expect(
        publishers.publishers,
        containsAll(<String>["Nathan", "Eyrolles"]),
      );
    });

    test('Should get books from publisher Nathan', () async {
      final isbndb = _createClient();
      final publisher = await isbndb.getPublisher("Nathan");
      expect(publisher, isA<Publisher>());
      expect(publisher!.name, "Nathan");
    });

    test('Should parse getPublisher books from object map', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET publisher/Nathan": {
            "name": "Nathan",
            "books": {
              "9781092297370": _book(
                title: "Learn Google Flutter Fast",
                isbn: "1092297370",
                isbn13: "9781092297370",
              ),
            },
          },
        },
      );

      final publisher = await isbndb.getPublisher("Nathan");

      expect(publisher, isNotNull);
      expect(publisher!.books, hasLength(1));
      expect(publisher.books.first.isbn13, "9781092297370");
    });

    test('Should get list of subjects matching "flutter"', () async {
      final isbndb = _createClient();
      final subjects = await isbndb.getSubjects("flutter");
      expect(subjects, isA<SubjectQueryResult>());
      expect(subjects.subjects, contains("flutter"));
    });

    test('Should get API key details', () async {
      final isbndb = _createClient();
      final keyDetails = await isbndb.getKeyDetails();
      expect(keyDetails, isA<KeyDetails>());
      expect(keyDetails.apiHost, "https://api2.isbndb.com");
      expect(keyDetails.planName, "Pro");
      expect(keyDetails.bulkLimit, 100);
      expect(keyDetails.planLimit.total, 10000);
      expect(keyDetails.planLimit.left, 9877);
      expect(keyDetails.planLimit.keyTotal, 1000);
      expect(keyDetails.planLimit.keySpent, 123);
      expect(keyDetails.planLimit.keyLeft, 877);
      expect(keyDetails.planLimit.limitedBy, PlanLimitAllowance.key);
    });

    test('Should keep parsing key details captured before API 2.7.1', () {
      final keyDetails = KeyDetails.fromJson({
        "api_host": "https://api2.isbndb.com",
        "plan_limit": {"total": 10000, "spent": 123, "left": 9877},
      });

      expect(keyDetails.planName, isEmpty);
      expect(keyDetails.bulkLimit, isNull);
      expect(keyDetails.planLimit.keyTotal, isNull);
      expect(keyDetails.planLimit.keySpent, 0);
      expect(keyDetails.planLimit.keyLeft, isNull);
      expect(keyDetails.planLimit.limitedBy, PlanLimitAllowance.subject);
    });

    test('Should preserve bulk limits through JSON and copyWith', () {
      final json = _defaultResponses()['GET key']!;
      final details = KeyDetails.fromJson(json);
      KeyDetails roundTrip(KeyDetails value) => KeyDetails.fromJson(
        jsonDecode(jsonEncode(value)) as Map<String, dynamic>,
      );

      expect(details.toJson()['bulk_limit'], 100);
      expect(roundTrip(details), details);
      final changed = details.copyWith(bulkLimit: 500);
      expect(changed.bulkLimit, 500);
      expect(changed.apiHost, details.apiHost);
      expect(changed.planLimit, details.planLimit);
      expect(roundTrip(changed), changed);
      expect(changed.copyWith(bulkLimit: null).bulkLimit, isNull);
      expect(details.bulkLimit, 100);
    });

    test('Should tolerate a null bulk limit from older API responses', () {
      final details = KeyDetails.fromJson({
        ..._defaultResponses()['GET key']!,
        'bulk_limit': null,
      });

      expect(details.bulkLimit, isNull);
      expect(details.planName, 'Pro');
    });

    test(
      'Should preserve the original key details constructor and callbacks',
      () {
        final limits = PlanLimit(total: 10000, spent: 123, left: 9877);
        final legacy = KeyDetails(
          apiHost: 'https://api2.isbndb.com',
          planName: 'Pro',
          planLimit: limits,
        );
        expect(legacy.bulkLimit, isNull);
        final details = legacy.copyWith(bulkLimit: 100);
        String legacyCallback(String host, String plan, PlanLimit planLimit) =>
            '$host $plan ${planLimit.left}';
        const expected = 'https://api2.isbndb.com Pro 9877';

        expect(details.when(legacyCallback), expected);
        expect(
          details.maybeWhen(legacyCallback, orElse: () => 'fallback'),
          expected,
        );
        expect(
          details.maybeWhen<String>(null, orElse: () => 'fallback'),
          'fallback',
        );
        expect(details.whenOrNull(legacyCallback), expected);
        expect(details.whenOrNull<String>(null), isNull);
        expect(details.bulkLimit, 100);
      },
    );

    test('Should tolerate an unknown plan limit allowance', () {
      final planLimit = PlanLimit.fromJson({
        "total": 10000,
        "spent": 123,
        "left": 9877,
        "limited_by": "organization",
      });

      expect(planLimit.limitedBy, PlanLimitAllowance.unknown);
    });

    test('Should get API global stats', () async {
      final isbndb = _createClient();
      final stats = await isbndb.getStats();
      expect(stats, isA<Stats>());
      expect(stats.books, 1000000);
      expect(stats.authors, 250000);
      expect(stats.publishers, 15000);
      expect(stats.subjects, 50000);
    });

    test('Should get updated book feed', () async {
      final isbndb = _createClient();
      final feed = await isbndb.getUpdatedBookFeed();

      expect(feed, isA<UpdatedBookFeed>());
      expect(feed.total, isNull);
      expect(feed.next, isNull);
      expect(feed.page, 1);
      expect(feed.pageSize, 100);
      expect(feed.updates, hasLength(2));
      expect(feed.updates.first.isbn13, "9781092297370");
      expect(feed.updates.first.status, UpdatedBookStatus.newBook);
      expect(feed.updates.last.status, UpdatedBookStatus.updated);
      expect(
        feed.updates.first.updatedAt,
        DateTime.parse("2026-03-27T12:30:00Z"),
      );
    });

    for (final entry in <String, Map<String, dynamic>>{
      'missing': {},
      'null': {'page': null},
      'legacy': {'page': 3},
    }.entries) {
      test('Should parse an update feed with a ${entry.key} page', () {
        final feed = UpdatedBookFeed.fromJson({
          'data': <Map<String, dynamic>>[],
          'page_size': 100,
          'next': null,
          ...entry.value,
        });

        expect(feed.page, entry.key == 'legacy' ? 3 : 1);
        expect(feed.pageSize, 100);
        expect(feed.updates, isEmpty);
      });
    }

    for (final entry in <String, Map<String, dynamic>>{
      'missing': {},
      'null': {'status': null},
      'unrecognized': {'status': 'restored'},
    }.entries) {
      test('Should accept ${entry.key} update statuses', () {
        final update = UpdatedBook.fromJson({
          'isbn13': '9781092297370',
          'updated_at': '2026-03-27T12:30:00Z',
          ...entry.value,
        });

        expect(update.isbn13, '9781092297370');
        expect(update.updatedAt, DateTime.utc(2026, 3, 27, 12, 30));
        expect(update.status, UpdatedBookStatus.unknown);
      });
    }

    test('Should preserve update status through JSON and copyWith', () {
      final json = <String, dynamic>{
        'isbn13': '9781092297370',
        'updated_at': '2026-03-27T12:30:00.000Z',
        'status': 'new',
      };
      final update = UpdatedBook.fromJson(json);

      expect(update.toJson(), json);
      expect(UpdatedBook.fromJson(update.toJson()), update);

      final changed = update.copyWith(status: UpdatedBookStatus.updated);
      expect(changed.isbn13, update.isbn13);
      expect(changed.updatedAt, update.updatedAt);
      expect(changed.status, UpdatedBookStatus.updated);
      expect(changed.toJson()['status'], 'updated');
      expect(UpdatedBook.fromJson(changed.toJson()), changed);
      expect(update.status, UpdatedBookStatus.newBook);
    });

    test('Should preserve the original updated book constructor', () {
      final update = UpdatedBook(
        isbn13: '9781092297370',
        updatedAt: DateTime.utc(2026, 3, 27, 12, 30),
      );

      expect(update.status, UpdatedBookStatus.unknown);
    });

    test('Should preserve two-field update callbacks with status metadata', () {
      final updatedAt = DateTime.utc(2026, 3, 27, 12, 30);
      final update = UpdatedBook(
        isbn13: '9781092297370',
        updatedAt: updatedAt,
        status: UpdatedBookStatus.newBook,
      );
      String legacyCallback(String isbn13, DateTime timestamp) =>
          '$isbn13@${timestamp.toIso8601String()}';
      final expected = '9781092297370@${updatedAt.toIso8601String()}';

      expect(update.when(legacyCallback), expected);
      expect(
        update.maybeWhen(legacyCallback, orElse: () => 'fallback'),
        expected,
      );
      expect(
        update.maybeWhen<String>(null, orElse: () => 'fallback'),
        'fallback',
      );
      expect(update.whenOrNull(legacyCallback), expected);
      expect(update.whenOrNull<String>(null), isNull);
      expect(update.status, UpdatedBookStatus.newBook);
    });

    test(
      'Should send expected query parameters for updated book feed',
      () async {
        RequestOptions? options;
        final isbndb = _createClient(
          onRequestCallback: (requestOptions) => options = requestOptions,
        );

        await isbndb.getUpdatedBookFeed(
          pageSize: 250,
          lastUpdated: DateTime(2026, 3, 27, 15, 45),
        );

        expect(options, isNotNull);
        expect(options!.path, contains("feeds/books/updates"));
        expect(options!.queryParameters, isNot(contains('page')));
        expect(options!.queryParameters["pageSize"], 250);
        expect(options!.queryParameters["lastUpdated"], "2026-03-27");
        expect(options!.queryParameters.containsKey("page_size"), isFalse);
      },
    );

    test(
      'Should reject unsupported feed pages without a cursor before a request',
      () async {
        var requestCount = 0;
        final isbndb = _createClient(onRequestCallback: (_) => requestCount++);

        for (final page in <int>[0, 2]) {
          await expectLater(
            () => isbndb.getUpdatedBookFeed(page: page),
            throwsA(isA<ArgumentError>()),
          );
        }
        expect(requestCount, 0);
      },
    );

    test(
      'Should accept the legacy first feed page without sending it',
      () async {
        RequestOptions? options;
        final isbndb = _createClient(
          onRequestCallback: (requestOptions) => options = requestOptions,
        );

        final feed = await isbndb.getUpdatedBookFeed(page: 1);

        expect(feed.page, 1);
        expect(options!.queryParameters, {'pageSize': 100});
      },
    );

    test('Should preserve four-field feed callbacks with cursor metadata', () {
      final feed = UpdatedBookFeed(page: 2, pageSize: 100, next: 'cursor');
      int legacyCallback(
        List<UpdatedBook> updates,
        int? total,
        int page,
        int pageSize,
      ) => page + pageSize;
      expect(feed.when(legacyCallback), 102);
      expect(feed.maybeWhen(legacyCallback, orElse: () => -1), 102);
      expect(feed.maybeWhen<int>(null, orElse: () => -1), -1);
      expect(feed.whenOrNull(legacyCallback), 102);
      expect(feed.whenOrNull<int>(null), isNull);
      expect(feed.copyWith(next: 'next-cursor').next, 'next-cursor');
      expect(feed.toJson()['next'], 'cursor');
    });

    test('Should paginate the update feed with an opaque cursor', () async {
      RequestOptions? options;
      final responses = _defaultResponses();
      final payload = Map<String, dynamic>.from(
        responses['GET feeds/books/updates'] as Map,
      );
      payload['next'] = 'opaque+/=cursor';
      responses['GET feeds/books/updates'] = payload;
      final isbndb = _createClient(
        responses: responses,
        onRequestCallback: (requestOptions) => options = requestOptions,
      );
      final first = await isbndb.getUpdatedBookFeed();
      expect(first.next, 'opaque+/=cursor');
      expect(first.page, 1);
      expect(options!.queryParameters, {'pageSize': 100});
      payload['next'] = null;
      final last = await isbndb.getUpdatedBookFeed(
        cursor: first.next,
        page: 2,
        lastUpdated: DateTime(2026, 3, 27),
        pageSize: 250,
      );
      expect(options!.queryParameters, {
        'cursor': 'opaque+/=cursor',
        'pageSize': 250,
      });
      expect(last.next, isNull);
      expect(last.page, 1);
    });

    test('Should parse getSubjects results from object map', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET subjects/flutter": {
            "total": 2,
            "subjects": {"s1": "flutter", "s2": "mobile"},
          },
        },
      );

      final subjects = await isbndb.getSubjects("flutter");

      expect(subjects.total, 2);
      expect(subjects.subjects, containsAll(<String>["flutter", "mobile"]));
    });

    test('Should get books matching subject "flutter"', () async {
      final isbndb = _createClient();
      final subject = await isbndb.getSubject("flutter");
      expect(subject, isA<Subject>());
      expect(subject!.subject, "flutter");
    });

    test('Should parse getSubject books from object map', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET subject/flutter": {
            "subject": "flutter",
            "books": {
              "9781680506952": _book(
                title: "Programming Flutter",
                isbn: "1680506955",
                isbn13: "9781680506952",
              ),
            },
          },
        },
      );

      final subject = await isbndb.getSubject("flutter");

      expect(subject, isNotNull);
      expect(subject!.books, hasLength(1));
      expect(subject.books.first.isbn13, "9781680506952");
    });

    test('Should send column name to API', () async {
      RequestOptions? options;
      final isbndb = _createClient(
        onRequestCallback: (requestOptions) => options = requestOptions,
      );

      await isbndb.getBooks("Google Flutter", column: BookColumn.title);

      expect(options, isNotNull);
      expect(options!.queryParameters["column"], "title");
      expect(options!.queryParameters.containsKey("column_enum"), isFalse);
    });

    test(
      'Should send expected query parameters for getBooks filters',
      () async {
        RequestOptions? options;
        final isbndb = _createClient(
          onRequestCallback: (requestOptions) => options = requestOptions,
        );

        await isbndb.getBooks(
          "Google Flutter",
          page: 2,
          pageSize: 5,
          year: 2024,
          edition: 2,
          shouldMatchAll: true,
          language: "en",
          column: BookColumn.subjects,
          publishedFrom: DateTime(2020, 1, 2),
          publishedTo: DateTime(2024, 12, 31),
        );

        expect(options, isNotNull);
        expect(options!.queryParameters["page"], 2);
        expect(options!.queryParameters["pageSize"], 5);
        expect(options!.queryParameters["year"], 2024);
        expect(options!.queryParameters["edition"], 2);
        expect(options!.queryParameters["shouldMatchAll"], true);
        expect(options!.queryParameters["language"], "en");
        expect(options!.queryParameters["column"], "subjects");
        expect(options!.queryParameters["publishedFrom"], "2020-01-02");
        expect(options!.queryParameters["publishedTo"], "2024-12-31");
        expect(options!.queryParameters.containsKey("column_enum"), isFalse);
        expect(options!.queryParameters.containsKey("offset"), isFalse);
      },
    );

    test('Should not send optional filters when not provided', () async {
      RequestOptions? options;
      final isbndb = _createClient(
        onRequestCallback: (requestOptions) => options = requestOptions,
      );

      await isbndb.getBooks("Google Flutter");

      expect(options, isNotNull);
      expect(options!.queryParameters["page"], 1);
      expect(options!.queryParameters["pageSize"], 20);
      expect(options!.queryParameters.containsKey("year"), isFalse);
      expect(options!.queryParameters.containsKey("edition"), isFalse);
      expect(options!.queryParameters.containsKey("shouldMatchAll"), isFalse);
      expect(options!.queryParameters.containsKey("language"), isFalse);
      expect(options!.queryParameters.containsKey("publishedFrom"), isFalse);
      expect(options!.queryParameters.containsKey("publishedTo"), isFalse);
      expect(options!.queryParameters.containsKey("column_enum"), isFalse);
      expect(options!.queryParameters.containsKey("column"), isFalse);
      expect(options!.queryParameters.containsKey("offset"), isFalse);
      expect(options!.queryParameters.containsKey("page_size"), isFalse);
    });

    test(
      'Should propagate page size rejection after the legacy allowance',
      () async {
        RequestOptions? options;
        final isbndb = _createClient(
          onRequestCallback: (requestOptions) => options = requestOptions,
          responses: {
            ..._defaultResponses(),
            'GET books/Google Flutter': {
              'errorMessage': 'pageSize must not exceed 100',
            },
          },
          statusCodes: {'GET books/Google Flutter': 400},
        );

        await expectLater(
          () => isbndb.getBooks('Google Flutter', pageSize: 250),
          throwsA(
            isA<ISBNdbException>()
                .having((exception) => exception.statusCode, 'statusCode', 400)
                .having(
                  (exception) => exception.message,
                  'message',
                  'pageSize must not exceed 100',
                )
                .having((exception) => exception.method, 'method', 'GET')
                .having(
                  (exception) => exception.path,
                  'path',
                  'books/Google Flutter',
                ),
          ),
        );

        expect(options, isNotNull);
        expect(options!.queryParameters["pageSize"], 250);
      },
    );

    test('Should send shouldMatchAll=false when explicitly provided', () async {
      RequestOptions? options;
      final isbndb = _createClient(
        onRequestCallback: (requestOptions) => options = requestOptions,
      );

      await isbndb.getBooks("Google Flutter", shouldMatchAll: false);

      expect(options, isNotNull);
      expect(options!.queryParameters["shouldMatchAll"], isFalse);
    });

    test(
      'Should send language and publication range for details endpoints',
      () async {
        final capturedRequests = <RequestOptions>[];
        final isbndb = _createClient(
          onRequestCallback: (requestOptions) {
            if (requestOptions.path.contains('/author/') ||
                requestOptions.path.contains('/publisher/') ||
                requestOptions.path.contains('/subject/')) {
              capturedRequests.add(requestOptions);
            }
          },
        );

        await isbndb.getAuthor(
          "Bussi Michel",
          language: "fr",
          publishedFrom: DateTime(2020, 1, 2),
          publishedTo: DateTime(2024, 12, 31),
        );
        await isbndb.getPublisher(
          "Nathan",
          language: "fr",
          publishedFrom: DateTime(2020, 1, 2),
          publishedTo: DateTime(2024, 12, 31),
        );
        await isbndb.getSubject(
          "flutter",
          language: "fr",
          publishedFrom: DateTime(2020, 1, 2),
          publishedTo: DateTime(2024, 12, 31),
        );

        expect(capturedRequests, hasLength(3));
        for (final request in capturedRequests) {
          expect(request.queryParameters["language"], "fr");
          expect(request.queryParameters["publishedFrom"], "2020-01-02");
          expect(request.queryParameters["publishedTo"], "2024-12-31");
        }
      },
    );

    test('Should not throw when msrp is non-numeric', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET book/9780000000000": {
            "book": {
              ..._book(
                title: "Unknown MSRP",
                isbn: "0000000000",
                isbn13: "9780000000000",
              ),
              "msrp": "N/A",
            },
          },
        },
      );

      final book = await isbndb.getBook("9780000000000");
      expect(book, isNotNull);
      expect(book!.msrp, isNull);
    });

    test('Should parse edition number and currency-aware list price', () {
      final book = Book.fromJson({
        ..._book(
          title: "Priced edition",
          isbn: "0134093410",
          isbn13: "9780134093413",
        ),
        "edition_number": 11,
        "list_price": {"amount": 249.99, "currency": "USD"},
      });

      expect(book.editionNumber, 11);
      expect(book.listPrice, isNotNull);
      expect(book.listPrice!.amount, 249.99);
      expect(book.listPrice!.currency, "USD");
      final serialized = jsonDecode(jsonEncode(book)) as Map<String, dynamic>;
      expect(serialized["edition_number"], 11);
      expect(
        serialized["list_price"],
        equals(<String, dynamic>{"amount": 249.99, "currency": "USD"}),
      );
    });

    test(
      'Should parse book oneOf fields when returned as object maps',
      () async {
        final book = Book.fromJson({
          ..._book(
            title: "Map payload",
            isbn: "4444444444",
            isbn13: "9784444444444",
          ),
          "authors": {"0": "Alice", "1": "Bob"},
          "subjects": {"0": "flutter"},
          "reviews": {"0": "Great"},
          "related": {"0": "9781680506952"},
        });

        expect(book.authors, equals(<String?>["Alice", "Bob"]));
        expect(book.subjects, equals(<String>["flutter"]));
        expect(book.reviews, equals(<String>["Great"]));
        expect(book.related, equals(<String>["9781680506952"]));
      },
    );

    test('Should throw ISBNdbException when API returns 401', () async {
      final isbndb = _createClient(
        statusCodes: {"GET book/9781092297370": 401},
      );

      await expectLater(
        () => isbndb.getBook("9781092297370"),
        throwsA(
          isA<ISBNdbException>()
              .having((exception) => exception.statusCode, "statusCode", 401)
              .having((exception) => exception.method, "method", "GET")
              .having(
                (exception) => exception.path,
                "path",
                "book/9781092297370",
              ),
        ),
      );
    });

    test('Should propagate common HTTP status codes from API', () async {
      const statusCodes = <int>[400, 401, 403, 404, 429, 500];

      for (final statusCode in statusCodes) {
        final isbndb = _createClient(
          responses: {
            ..._defaultResponses(),
            "GET book/9781092297370": {"message": "HTTP $statusCode error"},
          },
          statusCodes: {"GET book/9781092297370": statusCode},
        );

        await expectLater(
          () => isbndb.getBook("9781092297370"),
          throwsA(
            isA<ISBNdbException>()
                .having(
                  (exception) => exception.statusCode,
                  "statusCode",
                  statusCode,
                )
                .having(
                  (exception) => exception.message,
                  "message",
                  "HTTP $statusCode error",
                ),
          ),
        );
      }
    });

    for (final code in ['rate_limited', 'quota_exceeded', 'future_reason']) {
      for (final transport in [
        'bytes',
        'map',
        'json string',
        'resolved response',
      ]) {
        test('Should preserve $code from a $transport error', () async {
          final payload = {'errorMessage': 'Quota reached', 'code': code};
          final bytes = utf8.encode(jsonEncode(payload));
          final isbndb = switch (transport) {
            'bytes' => _createClient(
              responses: {'GET book/9781092297370': payload},
              statusCodes: {'GET book/9781092297370': 429},
            ),
            'resolved response' => _createClient(
              rawResponses: {'GET book/9781092297370': bytes},
              statusCodes: {'GET book/9781092297370': 429},
            ),
            _ => _createClientWithErrorResponseData(
              data: transport == 'map' ? payload : jsonEncode(payload),
              statusCode: 429,
            ),
          };

          await expectLater(
            () => isbndb.getBook('9781092297370'),
            throwsA(
              isA<ISBNdbException>()
                  .having((e) => e.code, 'code', code)
                  .having(
                    (e) => e.message,
                    'message',
                    transport == 'json string'
                        ? jsonEncode(payload)
                        : 'Quota reached',
                  )
                  .having((e) => e.statusCode, 'statusCode', 429)
                  .having((e) => e.method, 'method', 'GET')
                  .having((e) => e.path, 'path', 'book/9781092297370'),
            ),
          );
        });
      }
    }

    for (final entry in <String, Object?>{
      'missing': {'message': 'Quota reached'},
      'null': {'message': 'Quota reached', 'code': null},
      'non-string': {'message': 'Quota reached', 'code': 429},
      'blank': {'message': 'Quota reached', 'code': ' '},
      'non-JSON': 'Gateway timeout',
      'malformed JSON': utf8.encode('{"code":'),
      'JSON array': utf8.encode('["quota_exceeded"]'),
      'no response body': null,
    }.entries) {
      test('Should tolerate ${entry.key} API error codes', () async {
        final isbndb = _createClientWithErrorResponseData(
          data: entry.value,
          statusCode: 429,
        );

        await expectLater(
          () => isbndb.getBook('9781092297370'),
          throwsA(
            isA<ISBNdbException>()
                .having((e) => e.code, 'code', isNull)
                .having((e) => e.statusCode, 'statusCode', 429)
                .having((e) => e.cause, 'cause', isA<DioException>()),
          ),
        );
      });
    }

    test('Should read error_message field from API error payload', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "POST books": {"error_message": "Unsupported format."},
        },
        statusCodes: {"POST books": 415},
      );

      await expectLater(
        () => isbndb.getBooksFromISBNs(["9781092297370"]),
        throwsA(
          isA<ISBNdbException>()
              .having((exception) => exception.statusCode, "statusCode", 415)
              .having((exception) => exception.method, "method", "POST")
              .having((exception) => exception.path, "path", "books")
              .having(
                (exception) => exception.message,
                "message",
                "Unsupported format.",
              ),
        ),
      );
    });

    test('Should read errorMessage field from API error payload', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "POST books": {"errorMessage": "Too many ISBNs.", "code": null},
        },
        statusCodes: {"POST books": 400},
      );

      await expectLater(
        () => isbndb.getBooksFromISBNs(["9781092297370"]),
        throwsA(
          isA<ISBNdbException>()
              .having((exception) => exception.statusCode, "statusCode", 400)
              .having((exception) => exception.code, "code", isNull)
              .having(
                (exception) => exception.message,
                "message",
                "Too many ISBNs.",
              ),
        ),
      );
    });

    test(
      'Should fallback to raw text message for non-JSON API errors',
      () async {
        final isbndb = _createClient(
          rawResponses: {
            "GET book/9781092297370": utf8.encode("Gateway timeout"),
          },
          statusCodes: {"GET book/9781092297370": 500},
        );

        await expectLater(
          () => isbndb.getBook("9781092297370"),
          throwsA(
            isA<ISBNdbException>()
                .having((exception) => exception.statusCode, "statusCode", 500)
                .having(
                  (exception) => exception.message,
                  "message",
                  "Gateway timeout",
                ),
          ),
        );
      },
    );

    test(
      'Should fallback to default message when API payload is empty',
      () async {
        final isbndb = _createClient(
          rawResponses: {"GET book/9781092297370": utf8.encode("")},
          statusCodes: {"GET book/9781092297370": 500},
        );

        await expectLater(
          () => isbndb.getBook("9781092297370"),
          throwsA(
            isA<ISBNdbException>().having(
              (exception) => exception.message,
              "message",
              "Unable to get response from API server",
            ),
          ),
        );
      },
    );

    test('Should read message from Dio map error payload', () async {
      final isbndb = _createClientWithErrorResponseData(
        data: {"error_message": "Map payload error"},
        statusCode: 400,
      );

      await expectLater(
        () => isbndb.getBook("9781092297370"),
        throwsA(
          isA<ISBNdbException>()
              .having((exception) => exception.statusCode, "statusCode", 400)
              .having(
                (exception) => exception.message,
                "message",
                "Map payload error",
              ),
        ),
      );
    });

    test('Should read message from Dio string error payload', () async {
      final isbndb = _createClientWithErrorResponseData(
        data: "Upstream failure",
        statusCode: 502,
      );

      await expectLater(
        () => isbndb.getBook("9781092297370"),
        throwsA(
          isA<ISBNdbException>()
              .having((exception) => exception.statusCode, "statusCode", 502)
              .having(
                (exception) => exception.message,
                "message",
                "Upstream failure",
              ),
        ),
      );
    });

    test(
      'Should fallback to Dio message when no response payload is available',
      () async {
        final isbndb = _createClientWithErrorResponseData(
          data: null,
          statusCode: null,
          type: DioExceptionType.connectionTimeout,
          errorMessage: "Request timed out",
        );

        await expectLater(
          () => isbndb.getBook("9781092297370"),
          throwsA(
            isA<ISBNdbException>()
                .having(
                  (exception) => exception.statusCode,
                  "statusCode",
                  isNull,
                )
                .having(
                  (exception) => exception.message,
                  "message",
                  "Request timed out",
                )
                .having(
                  (exception) => exception.cause,
                  "cause",
                  isA<DioException>().having(
                    (error) => error.type,
                    "type",
                    DioExceptionType.connectionTimeout,
                  ),
                ),
          ),
        );
      },
    );

    test(
      'Should throw ISBNdbException when response JSON is not an object',
      () async {
        final isbndb = _createClient(
          rawResponses: {
            "GET book/9784444444444": utf8.encode('["unexpected", "shape"]'),
          },
        );

        await expectLater(
          () => isbndb.getBook("9784444444444"),
          throwsA(
            isA<ISBNdbException>()
                .having(
                  (exception) => exception.message,
                  "message",
                  "Received an invalid response format from API server",
                )
                .having((exception) => exception.method, "method", "GET")
                .having(
                  (exception) => exception.path,
                  "path",
                  "book/9784444444444",
                ),
          ),
        );
      },
    );

    test('Should throw ISBNdbException when network call fails', () async {
      final isbndb = _createClient(
        failureTypes: {
          "GET book/9785555555555": DioExceptionType.connectionError,
        },
      );

      await expectLater(
        () => isbndb.getBook("9785555555555"),
        throwsA(
          isA<ISBNdbException>()
              .having((exception) => exception.statusCode, "statusCode", isNull)
              .having((exception) => exception.method, "method", "GET")
              .having(
                (exception) => exception.path,
                "path",
                "book/9785555555555",
              )
              .having(
                (exception) => exception.cause,
                "cause",
                isA<DioException>(),
              ),
        ),
      );
    });

    test('Should throw ISBNdbException when request times out', () async {
      final isbndb = _createClient(
        failureTypes: {
          "GET book/9785555555555": DioExceptionType.connectionTimeout,
        },
      );

      await expectLater(
        () => isbndb.getBook("9785555555555"),
        throwsA(
          isA<ISBNdbException>()
              .having((exception) => exception.statusCode, "statusCode", isNull)
              .having((exception) => exception.method, "method", "GET")
              .having(
                (exception) => exception.path,
                "path",
                "book/9785555555555",
              )
              .having(
                (exception) => exception.cause,
                "cause",
                isA<DioException>().having(
                  (error) => error.type,
                  "type",
                  DioExceptionType.connectionTimeout,
                ),
              ),
        ),
      );
    });

    test('Should throw ISBNdbException when model parsing fails', () async {
      final isbndb = _createClient(
        responses: {
          ..._defaultResponses(),
          "GET book/9783333333333": {
            "book": {"isbn": "3333333333", "isbn13": "9783333333333"},
          },
        },
      );

      await expectLater(
        () => isbndb.getBook("9783333333333"),
        throwsA(
          isA<ISBNdbException>()
              .having(
                (exception) => exception.message,
                "message",
                "Received an unexpected data format from API server",
              )
              .having((exception) => exception.method, "method", "GET")
              .having(
                (exception) => exception.path,
                "path",
                "book/9783333333333",
              )
              .having((exception) => exception.cause, "cause", isNotNull),
        ),
      );
    });

    test('Should parse partial and ISO date_published values', () async {
      final yearBook = Book.fromJson({
        ..._book(
          title: "Year Book",
          isbn: "1111111111",
          isbn13: "9781111111111",
        ),
        "date_published": "1998",
      });
      final monthBook = Book.fromJson({
        ..._book(
          title: "Month Book",
          isbn: "3333333333",
          isbn13: "9783333333333",
        ),
        "date_published": "2022-03",
      });
      final dateBook = Book.fromJson({
        ..._book(
          title: "Date Book",
          isbn: "4444444444",
          isbn13: "9784444444444",
        ),
        "date_published": "2022-03-25",
      });
      final isoBook = Book.fromJson({
        ..._book(
          title: "ISO Book",
          isbn: "2222222222",
          isbn13: "9782222222222",
        ),
        "date_published": "2022-03-25t10:20:30z",
      });

      expect(yearBook.datePublished, DateTime(1998));
      expect(monthBook.datePublished, DateTime(2022, 3));
      expect(dateBook.datePublished, DateTime(2022, 3, 25));
      expect(isoBook.datePublished, DateTime.parse("2022-03-25T10:20:30Z"));
      expect(dateBook.toJson()["date_published"], "2022-03-25");
    });

    test('Should reject invalid date_published values', () {
      final book = Book.fromJson({
        ..._book(
          title: "Invalid Date Book",
          isbn: "5555555555",
          isbn13: "9785555555555",
        ),
        "date_published": "2022-02-31",
      });

      expect(book.datePublished, isNull);
    });
  });
}

ISBNdb _createClient({
  Map<String, Map<String, dynamic>>? responses,
  Map<String, int>? statusCodes,
  Map<String, List<int>>? rawResponses,
  Map<String, DioExceptionType>? failureTypes,
  void Function(RequestOptions options)? onRequestCallback,
}) {
  final dio = Dio()
    ..interceptors.add(
      _StubApiInterceptor(
        responses: responses ?? _defaultResponses(),
        statusCodes: statusCodes ?? const {},
        rawResponses: rawResponses ?? const {},
        failureTypes: failureTypes ?? const {},
        onRequestCallback: onRequestCallback,
      ),
    );
  return ISBNdb("test-api-key", dio: dio);
}

ISBNdb _createClientWithErrorResponseData({
  required Object? data,
  int? statusCode = 500,
  DioExceptionType type = DioExceptionType.badResponse,
  String? errorMessage,
}) {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              type: type,
              message: errorMessage,
              response: statusCode == null
                  ? null
                  : Response<Object?>(
                      requestOptions: options,
                      statusCode: statusCode,
                      data: data,
                    ),
            ),
          );
        },
      ),
    );
  return ISBNdb("test-api-key", dio: dio);
}

Map<String, Map<String, dynamic>> _defaultResponses() => {
  "GET author/Bussi Michel": {
    "author": "Bussi Michel",
    "books": [
      _book(
        title: "Nymphéas Noirs",
        isbn: "2266246197",
        isbn13: "9782266246194",
      ),
    ],
  },
  "GET authors/werber": {
    "total": 1,
    "authors": ["Bernard Werber"],
  },
  "GET book/9781092297370": {
    "book": _book(
      title: "Learn Google Flutter Fast",
      isbn: "1092297370",
      isbn13: "9781092297370",
      msrp: "39.99",
    ),
  },
  "GET books/Google Flutter": {
    "total": 1,
    "page": 1,
    "page_size": 20,
    "books": [
      _book(
        title: "Learn Google Flutter Fast",
        isbn: "1092297370",
        isbn13: "9781092297370",
      ),
    ],
  },
  "POST books": {
    "total": 2,
    "data": [
      _book(
        title: "Learn Google Flutter Fast",
        isbn: "1092297370",
        isbn13: "9781092297370",
      ),
      _book(
        title: "Programming Flutter",
        isbn: "1680506955",
        isbn13: "9781680506952",
      ),
    ],
  },
  "GET publishers/Nathan": {
    "total": 1,
    "publishers": ["Nathan"],
  },
  "GET publisher/Nathan": {"name": "Nathan", "books": []},
  "GET subjects/flutter": {
    "total": 1,
    "subjects": ["flutter"],
  },
  "GET subject/flutter": {"subject": "flutter", "books": []},
  "GET feeds/books/updates": {
    "data": [
      {
        "isbn13": "9781092297370",
        "updated_at": "2026-03-27T12:30:00Z",
        "status": "new",
      },
      {
        "isbn13": "9781680506952",
        "updated_at": "2026-03-27T12:45:00Z",
        "status": "updated",
      },
    ],
    "page_size": 100,
  },
  "GET key": {
    "api_host": "https://api2.isbndb.com",
    "plan_name": "Pro",
    "bulk_limit": 100,
    "plan_limit": {
      "total": 10000,
      "spent": 123,
      "left": 9877,
      "key_total": 1000,
      "key_spent": 123,
      "key_left": 877,
      "limited_by": "key",
    },
  },
  "GET stats": {
    "books": 1000000,
    "authors": 250000,
    "publishers": 15000,
    "subjects": 50000,
  },
};

Map<String, dynamic> _book({
  required String title,
  required String isbn,
  required String isbn13,
  dynamic msrp,
}) => <String, dynamic>{
  "title": title,
  "isbn": isbn,
  "isbn13": isbn13,
  if (msrp != null) "msrp": msrp,
};

class _StubApiInterceptor extends Interceptor {
  _StubApiInterceptor({
    required this.responses,
    required this.statusCodes,
    required this.rawResponses,
    required this.failureTypes,
    this.onRequestCallback,
  });

  final Map<String, Map<String, dynamic>> responses;
  final Map<String, int> statusCodes;
  final Map<String, List<int>> rawResponses;
  final Map<String, DioExceptionType> failureTypes;
  final void Function(RequestOptions options)? onRequestCallback;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    onRequestCallback?.call(options);

    final uri = Uri.parse(options.path);
    final endpoint = Uri.decodeComponent(
      uri.path.startsWith("/") ? uri.path.substring(1) : uri.path,
    );
    final key = "${options.method.toUpperCase()} $endpoint";
    final simulatedFailureType = failureTypes[key];
    if (simulatedFailureType != null) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: simulatedFailureType,
          message: "Simulated request failure for $key",
        ),
      );
      return;
    }

    final rawPayload = rawResponses[key];
    if (rawPayload != null) {
      handler.resolve(
        Response<List<int>>(
          requestOptions: options,
          statusCode: statusCodes[key] ?? 200,
          data: rawPayload,
        ),
      );
      return;
    }

    final payload = responses[key];
    final statusCode = statusCodes[key] ?? 200;

    if (payload == null) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          error: "No stub response for $key",
        ),
      );
      return;
    }

    if (statusCode != 200) {
      handler.reject(
        DioException(
          requestOptions: options,
          response: Response<List<int>>(
            requestOptions: options,
            statusCode: statusCode,
            data: utf8.encode(jsonEncode(payload)),
          ),
          type: DioExceptionType.badResponse,
        ),
      );
      return;
    }

    handler.resolve(
      Response<List<int>>(
        requestOptions: options,
        statusCode: statusCode,
        data: utf8.encode(jsonEncode(payload)),
      ),
    );
  }
}
