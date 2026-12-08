import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OpenAPI snapshot contract', () {
    late Map<String, dynamic> spec;

    setUpAll(() {
      spec = _readJsonFile('api/upstream/isbndb-openapi.json');
    });

    test('tracks ISBNdb OpenAPI 2.9.3', () {
      final info = Map<String, dynamic>.from(spec['info'] as Map);

      expect(info['version'], '2.9.3');
    });

    test('contains all public endpoints currently exposed by the package', () {
      final paths = _paths(spec).keys.toSet();

      expect(
        paths,
        containsAll(<String>{
          '/book/{isbn}',
          '/books',
          '/books/{query}',
          '/search/books',
          '/author/{name}',
          '/authors/{query}',
          '/publisher/{name}',
          '/publishers/{query}',
          '/subject/{name}',
          '/subjects/{query}',
          '/feeds/books/updates',
          '/thema',
          '/thema/{code}',
          '/thema/{code}/books',
          '/key',
          '/stats',
        }),
      );
    });

    test('/books/{query} documents all supported filters', () {
      final parameterNames = _parameterNames(spec, '/books/{query}', 'get');

      expect(
        parameterNames,
        containsAll(<String>{
          'query',
          'page',
          'pageSize',
          'year',
          'edition',
          'shouldMatchAll',
          'language',
          'column',
          'publishedFrom',
          'publishedTo',
          'thema',
        }),
      );
    });

    test('detail endpoints document publication range filters', () {
      for (final path in <String>[
        '/author/{name}',
        '/publisher/{name}',
        '/subject/{name}',
      ]) {
        final parameterNames = _parameterNames(spec, path, 'get');

        expect(
          parameterNames,
          containsAll(<String>{
            'language',
            'page',
            'pageSize',
            'publishedFrom',
            'publishedTo',
          }),
          reason: 'Missing expected filters on $path',
        );
      }
    });

    test('documents search/detail and update feed page size limits', () {
      final info = Map<String, dynamic>.from(spec['info'] as Map);
      final description = info['description'] as String;

      expect(description, contains('capped at **100**'));

      for (final path in <String>[
        '/books/{query}',
        '/search/books',
        '/author/{name}',
        '/authors/{query}',
        '/publisher/{name}',
        '/publishers/{query}',
        '/subject/{name}',
        '/subjects/{query}',
        '/thema',
        '/thema/{code}/books',
      ]) {
        final pageSize = _parameter(spec, path, 'get', 'pageSize');
        final pageSizeDescription = pageSize['description'] as String;

        expect(
          pageSizeDescription,
          contains('maximum of 100'),
          reason: 'Unexpected pageSize limit for $path',
        );
        expect(
          pageSizeDescription,
          contains('400 Bad Request'),
          reason: 'Missing pageSize rejection behavior for $path',
        );
      }

      final updateFeedPageSize = _parameter(
        spec,
        '/feeds/books/updates',
        'get',
        'pageSize',
      );
      final updateFeedSchema = Map<String, dynamic>.from(
        updateFeedPageSize['schema'] as Map,
      );
      expect(updateFeedSchema['maximum'], 1000);
    });

    test('keeps deprecated subject fields and endpoints available', () {
      final bookProperties = Map<String, dynamic>.from(
        _schema(spec, 'Book')['properties'] as Map,
      );
      final subjects = Map<String, dynamic>.from(
        bookProperties['subjects'] as Map,
      );
      expect(subjects['type'], 'array');
      expect(subjects['items'], containsPair('type', 'string'));
      expect(subjects['deprecated'], isTrue);
      expect(subjects['description'], contains('use `thema` instead'));

      final searchFilters = Map<String, dynamic>.from(
        _schema(spec, 'SearchQueryFilters')['properties'] as Map,
      );
      final subjectFilter = Map<String, dynamic>.from(
        searchFilters['subject'] as Map,
      );
      expect(subjectFilter['type'], 'string');
      expect(subjectFilter['deprecated'], isTrue);

      final subjectParameter = _parameter(
        spec,
        '/search/books',
        'get',
        'subject',
      );
      expect(subjectParameter['deprecated'], isTrue);
      expect(subjectParameter['schema'], containsPair('type', 'string'));
      expect(subjectParameter['schema'], containsPair('deprecated', true));

      for (final path in <String>['/subject/{name}', '/subjects/{query}']) {
        final operation = _operation(spec, path, 'get');
        expect(operation['deprecated'], isTrue, reason: path);
        expect(operation['responses'], contains('200'), reason: path);
      }
    });

    test('documents optional nullable book genres as strings', () {
      final book = _schema(spec, 'Book');
      final properties = Map<String, dynamic>.from(book['properties'] as Map);
      final genres = Map<String, dynamic>.from(properties['genres'] as Map);

      expect(book['required'], isNot(contains('genres')));
      expect(genres['type'], 'array');
      expect(genres['items'], containsPair('type', 'string'));
      expect(genres['nullable'], isTrue);
      expect(genres, containsPair('default', null));
      expect(genres['description'], contains('most relevant first'));
      expect(genres['description'], contains('Absent when no genre'));
    });

    test('documents Thema on books and both search endpoints', () {
      final properties = Map<String, dynamic>.from(
        _schema(spec, 'Book')['properties'] as Map,
      );
      final thema = Map<String, dynamic>.from(properties['thema'] as Map);
      expect(thema['type'], 'array');
      expect(thema['nullable'], isTrue);
      expect(
        thema['items'],
        containsPair(r'$ref', '#/components/schemas/ThemaEntry'),
      );

      for (final path in ['/books/{query}', '/search/books']) {
        final filter = _parameter(spec, path, 'get', 'thema');
        expect(filter['schema'], containsPair('type', 'string'));
        expect(filter['description'], contains('comma-separated, up to 5'));
        expect(filter['description'], contains('1,000'));
      }
      expect(
        _parameterNames(spec, '/search/books', 'get'),
        containsAll({
          'isbn',
          'isbn13',
          'author',
          'text',
          'subject',
          'publisher',
          'thema',
          'page',
          'pageSize',
          'publishedFrom',
          'publishedTo',
        }),
      );
    });

    test('documents Thema navigation and book filters', () {
      expect(_parameterNames(spec, '/thema', 'get'), {
        'parent',
        'type',
        'q',
        'codes',
        'withAncestors',
        'page',
        'pageSize',
      });
      expect(
        _parameter(spec, '/thema', 'get', 'codes')['description'],
        contains('comma-separated, up to 100'),
      );
      expect(
        _parameter(spec, '/thema', 'get', 'withAncestors')['schema'],
        containsPair('default', false),
      );
      expect(_parameterNames(spec, '/thema/{code}', 'get'), {'code'});
      expect(_parameterNames(spec, '/thema/{code}/books', 'get'), {
        'code',
        'includeDescendants',
        'language',
        'page',
        'pageSize',
        'publishedFrom',
        'publishedTo',
      });
      expect(
        _parameter(
          spec,
          '/thema/{code}/books',
          'get',
          'includeDescendants',
        )['schema'],
        containsPair('default', true),
      );
      expect(
        _operation(spec, '/thema/{code}/books', 'get')['description'],
        contains('At most 1,000 books'),
      );
    });

    test('documents Thema response fields and classification types', () {
      for (final entry in <String, Set<String>>{
        'ThemaEntry': {'code', 'name', 'type', 'main'},
        'ThemaNode': {'code', 'name', 'type', 'has_children'},
        'ThemaListResponse': {'total', 'page', 'page_size', 'codes'},
        'ThemaDetailsResponse': {
          'code',
          'name',
          'type',
          'ancestors',
          'children',
        },
        'ThemaBooksResponse': {'thema', 'books', 'total', 'page', 'page_size'},
      }.entries) {
        expect(
          Set<String>.from(_schema(spec, entry.key)['required'] as List),
          entry.value,
          reason: entry.key,
        );
      }
      for (final name in ['ThemaEntry', 'ThemaNode', 'ThemaDetailsResponse']) {
        final properties = _schema(spec, name)['properties'] as Map;
        expect(
          (properties['type'] as Map)['enum'],
          {
            'subject',
            'place',
            'language',
            'time',
            'education',
            'interest',
            'style',
          }.toList(),
        );
      }
      final details =
          _schema(spec, 'ThemaDetailsResponse')['properties'] as Map;
      expect(details['parent'], containsPair('nullable', true));
      expect(details['replaced_from'], containsPair('nullable', true));
    });

    test(
      'keeps the deprecated subjects search column in the accepted enum',
      () {
        final column = _parameter(spec, '/books/{query}', 'get', 'column');
        final columnSchema = Map<String, dynamic>.from(column['schema'] as Map);
        final subjectsDescription = (column['description'] as String)
            .split('\n')
            .singleWhere((line) => line.startsWith('* `subjects`'));

        expect(columnSchema['enum'], contains('subjects'));
        expect(subjectsDescription, contains('Deprecated'));
      },
    );

    test('documents subscription and per-key quota counters', () {
      final planLimit = _schema(spec, 'PlanLimit');
      final requiredFields = Set<String>.from(planLimit['required'] as List);
      final properties = Map<String, dynamic>.from(
        planLimit['properties'] as Map,
      );

      expect(requiredFields, {'total', 'spent', 'left'});
      expect(
        properties.keys,
        containsAll(<String>{
          'total',
          'spent',
          'left',
          'key_total',
          'key_spent',
          'key_left',
          'limited_by',
        }),
      );
      expect((properties['key_total'] as Map)['nullable'], isTrue);
      expect((properties['key_spent'] as Map)['default'], 0);
      expect((properties['key_left'] as Map)['nullable'], isTrue);

      final limitedBy = Map<String, dynamic>.from(
        properties['limited_by'] as Map,
      );
      expect(limitedBy['default'], 'subject');
      expect(limitedBy['enum'], containsAll(<String>['subject', 'key']));
    });

    test('/books accepts ISBN strings in the JSON isbns field', () {
      final postOperation = _operation(spec, '/books', 'post');
      final requestBody = Map<String, dynamic>.from(
        postOperation['requestBody'] as Map,
      );
      final content = Map<String, dynamic>.from(requestBody['content'] as Map);

      final json = content['application/json'] as Map;
      expect(
        json['schema'],
        containsPair(r'$ref', '#/components/schemas/GetBooksMultipleRequest'),
      );

      final requestSchema = _schema(spec, 'GetBooksMultipleRequest');
      final properties = Map<String, dynamic>.from(
        requestSchema['properties'] as Map,
      );
      final isbns = Map<String, dynamic>.from(properties['isbns'] as Map);
      final items = Map<String, dynamic>.from(isbns['items'] as Map);

      expect(requestSchema['required'], contains('isbns'));
      expect(isbns['type'], 'array');
      expect(isbns['maxItems'], 1000);
      expect(items['type'], 'string');
    });

    test('/books deprecates form bodies with repeated isbns[] fields', () {
      final postOperation = _operation(spec, '/books', 'post');
      final requestBody = postOperation['requestBody'] as Map;
      final content = requestBody['content'] as Map;
      final form = content['application/x-www-form-urlencoded'] as Map;
      final schema = form['schema'] as Map;
      final properties = schema['properties'] as Map;
      final isbns = properties['isbns[]'] as Map;

      expect(schema['deprecated'], isTrue);
      expect(schema['required'], ['isbns[]']);
      expect(isbns['type'], 'array');
      expect(isbns['maxItems'], 1000);
      expect(isbns['items'], containsPair('type', 'string'));
    });

    test('/books/{query} documents its paginated response', () {
      final operation = _operation(spec, '/books/{query}', 'get');
      final responses = Map<String, dynamic>.from(
        operation['responses'] as Map,
      );
      final success = Map<String, dynamic>.from(responses['200'] as Map);
      final content = Map<String, dynamic>.from(success['content'] as Map);
      final json = Map<String, dynamic>.from(
        content['application/json'] as Map,
      );
      final responseSchema = Map<String, dynamic>.from(json['schema'] as Map);

      expect(
        responseSchema[r'$ref'],
        '#/components/schemas/SearchBooksPaginatedResponse',
      );

      final paginatedSchema = _schema(spec, 'SearchBooksPaginatedResponse');
      final requiredFields = List<String>.from(
        paginatedSchema['required'] as List,
      );
      expect(
        requiredFields,
        containsAll(<String>['books', 'total', 'page', 'page_size']),
      );
    });

    test('documents current book, prices, dates, and error contracts', () {
      final book = _schema(spec, 'Book');
      final bookProperties = Map<String, dynamic>.from(
        book['properties'] as Map,
      );
      final publishedDate = Map<String, dynamic>.from(
        bookProperties['date_published'] as Map,
      );

      expect(publishedDate['type'], 'string');
      expect(publishedDate, isNot(contains('format')));
      expect(bookProperties, isNot(contains('prices')));

      final edition = Map<String, dynamic>.from(
        bookProperties['edition'] as Map,
      );
      final editionNumber = Map<String, dynamic>.from(
        bookProperties['edition_number'] as Map,
      );
      final msrp = Map<String, dynamic>.from(bookProperties['msrp'] as Map);
      final listPrice = Map<String, dynamic>.from(
        bookProperties['list_price'] as Map,
      );
      final excerpt = Map<String, dynamic>.from(
        bookProperties['excerpt'] as Map,
      );

      expect(edition['deprecated'], isTrue);
      expect(editionNumber['type'], 'integer');
      expect(msrp['deprecated'], isTrue);
      expect(excerpt['deprecated'], isTrue);
      expect(
        (listPrice['oneOf'] as List).single,
        containsPair(r'$ref', '#/components/schemas/ListPrice'),
      );

      final listPriceSchema = _schema(spec, 'ListPrice');
      expect(Set<String>.from(listPriceSchema['required'] as List), {
        'amount',
        'currency',
      });
      final listPriceProperties = Map<String, dynamic>.from(
        listPriceSchema['properties'] as Map,
      );
      expect(listPriceProperties['amount'], containsPair('type', 'number'));
      expect(listPriceProperties['currency'], containsPair('type', 'string'));

      final getBookResponse = _schema(spec, 'GetBookResponse');
      final getBookProperties = Map<String, dynamic>.from(
        getBookResponse['properties'] as Map,
      );
      final responseBook = Map<String, dynamic>.from(
        getBookProperties['book'] as Map,
      );
      expect(responseBook[r'$ref'], '#/components/schemas/BookWithPrices');

      final errorResponse = _schema(spec, 'ErrorResponse');
      final errorProperties = Map<String, dynamic>.from(
        errorResponse['properties'] as Map,
      );
      expect(errorProperties, contains('errorMessage'));
      expect(errorProperties, isNot(contains('error_message')));
    });

    test('documents related ISBNs with an optional nullable binding', () {
      final book = _schema(spec, 'Book');
      final bookProperties = Map<String, dynamic>.from(
        book['properties'] as Map,
      );
      final otherIsbns = Map<String, dynamic>.from(
        bookProperties['other_isbns'] as Map,
      );

      expect(otherIsbns['type'], 'array');
      expect(otherIsbns['nullable'], isTrue);
      expect(
        otherIsbns['items'],
        containsPair(r'$ref', '#/components/schemas/RelatedIsbn'),
      );

      final relatedIsbn = _schema(spec, 'RelatedIsbn');
      final properties = Map<String, dynamic>.from(
        relatedIsbn['properties'] as Map,
      );
      final relation = Map<String, dynamic>.from(properties['relation'] as Map);

      expect(relatedIsbn['required'], unorderedEquals(['isbn', 'relation']));
      expect(properties['isbn'], containsPair('type', 'string'));
      expect(properties['binding'], containsPair('type', 'string'));
      expect(properties['binding'], containsPair('nullable', true));
      expect(relation['type'], 'string');
      expect(
        relation['enum'],
        unorderedEquals([
          'format',
          'volume',
          'set',
          'translation',
          'edition',
          'related',
        ]),
      );
    });

    test('ErrorResponse documents optional machine-readable quota reasons', () {
      final schema = _schema(spec, 'ErrorResponse');
      final properties = Map<String, dynamic>.from(schema['properties'] as Map);
      final code = Map<String, dynamic>.from(properties['code'] as Map);

      expect(schema['required'] as List, isNot(contains('code')));
      expect(code['type'], 'string');
      expect(code['nullable'], isTrue);
      expect(code, containsPair('default', null));
      expect(code['enum'], unorderedEquals(['rate_limited', 'quota_exceeded']));
      expect(code['description'], contains('429 only'));
    });

    test('/feeds/books/updates documents the update feed filters', () {
      final parameterNames = _parameterNames(
        spec,
        '/feeds/books/updates',
        'get',
      );

      expect(parameterNames, <String>{'pageSize', 'lastUpdated', 'cursor'});
    });

    test(
      'UpdatedBooksResponse uses cursor pagination without page or total',
      () {
        final schema = _schema(spec, 'UpdatedBooksResponse');
        final requiredFields = List<String>.from(schema['required'] as List);

        expect(requiredFields, unorderedEquals(<String>['data', 'page_size']));
        expect(requiredFields, isNot(contains('total')));
        final properties = Map<String, dynamic>.from(
          schema['properties'] as Map,
        );
        expect(properties['next'], containsPair('type', 'string'));
        expect(properties['next'], containsPair('nullable', true));
        expect(properties, isNot(contains('page')));
        expect(properties, isNot(contains('total')));
        final pagination = _schema(spec, 'UnlimitedPaginationFilter');
        expect(pagination['properties'], isNot(contains('page')));
      },
    );

    test('UpdatedBook requires the documented new or updated status', () {
      final schema = _schema(spec, 'UpdatedBook');
      final requiredFields = List<String>.from(schema['required'] as List);
      final properties = Map<String, dynamic>.from(schema['properties'] as Map);
      final status = Map<String, dynamic>.from(properties['status'] as Map);
      final statusSchema = _schema(spec, 'UpdatedBookStatus');

      expect(
        requiredFields,
        containsAll(<String>['isbn13', 'updated_at', 'status']),
      );
      expect(status[r'$ref'], '#/components/schemas/UpdatedBookStatus');
      expect(statusSchema['type'], 'string');
      expect(statusSchema['enum'], unorderedEquals(<String>['new', 'updated']));
    });

    test('KeyResponse requires the current plan name and bulk limit', () {
      final schema = _schema(spec, 'KeyResponse');
      final requiredFields = List<String>.from(schema['required'] as List);
      final properties = Map<String, dynamic>.from(schema['properties'] as Map);

      expect(requiredFields, containsAll(['plan_name', 'bulk_limit']));
      expect(properties['plan_name'], containsPair('type', 'string'));
      expect(properties['bulk_limit'], containsPair('type', 'integer'));
    });
  });

  group('Live smoke fixtures', () {
    late Map<String, dynamic> fixtures;

    setUpAll(() {
      fixtures = _readJsonFile('api/smoke/known_queries.json');
    });

    test('contains known ISBN fixtures for single and batch requests', () {
      final books = Map<String, dynamic>.from(fixtures['books'] as Map);
      final singleIsbn = books['single_isbn13'] as String;
      final batchIsbns = List<String>.from(books['batch_isbn13'] as List);

      expect(singleIsbn, isNotEmpty);
      expect(batchIsbns, hasLength(greaterThanOrEqualTo(2)));
      expect(batchIsbns, contains(singleIsbn));
    });

    test(
      'contains detail fixtures for author, publisher and subject endpoints',
      () {
        final authors = Map<String, dynamic>.from(fixtures['authors'] as Map);
        final publishers = Map<String, dynamic>.from(
          fixtures['publishers'] as Map,
        );
        final subjects = Map<String, dynamic>.from(fixtures['subjects'] as Map);

        expect(authors['search_query'], isA<String>());
        expect(authors['detail_name'], isA<String>());
        expect(publishers['search_query'], isA<String>());
        expect(publishers['detail_name'], isA<String>());
        expect(subjects['search_query'], isA<String>());
        expect(subjects['detail_name'], isA<String>());
      },
    );
  });
}

Map<String, dynamic> _readJsonFile(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: 'Missing fixture file: $path');
  return Map<String, dynamic>.from(jsonDecode(file.readAsStringSync()) as Map);
}

Map<String, dynamic> _paths(Map<String, dynamic> spec) {
  return Map<String, dynamic>.from(spec['paths'] as Map);
}

Map<String, dynamic> _operation(
  Map<String, dynamic> spec,
  String path,
  String method,
) {
  final pathItem = Map<String, dynamic>.from(_paths(spec)[path] as Map);
  return Map<String, dynamic>.from(pathItem[method] as Map);
}

Set<String> _parameterNames(
  Map<String, dynamic> spec,
  String path,
  String method,
) {
  final operation = _operation(spec, path, method);
  final parameters = List<Map<String, dynamic>>.from(
    (operation['parameters'] as List).map(
      (item) => Map<String, dynamic>.from(item as Map),
    ),
  );
  return parameters.map((parameter) => parameter['name'] as String).toSet();
}

Map<String, dynamic> _parameter(
  Map<String, dynamic> spec,
  String path,
  String method,
  String name,
) {
  final operation = _operation(spec, path, method);
  final parameters = List<Map<String, dynamic>>.from(
    (operation['parameters'] as List).map(
      (item) => Map<String, dynamic>.from(item as Map),
    ),
  );
  return parameters.singleWhere((parameter) => parameter['name'] == name);
}

Map<String, dynamic> _schema(Map<String, dynamic> spec, String name) {
  final components = Map<String, dynamic>.from(spec['components'] as Map);
  final schemas = Map<String, dynamic>.from(components['schemas'] as Map);
  return Map<String, dynamic>.from(schemas[name] as Map);
}
