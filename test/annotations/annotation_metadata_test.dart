import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ResponsiveView is a const marker with no configuration', () {
    const marker = ResponsiveView();
    expect(marker, isA<ResponsiveView>());
  });

  test('DesignSystemComponent stores name and category', () {
    const marker = DesignSystemComponent(
      name: 'PrimaryButton',
      category: 'actions',
    );
    expect(marker.name, 'PrimaryButton');
    expect(marker.category, 'actions');
  });

  test('DesignSystemComponent fields are nullable', () {
    const marker = DesignSystemComponent();
    expect(marker.name, isNull);
    expect(marker.category, isNull);
  });
}
