/// flutter_dsl: annotation + extension based responsive layout and
/// design-system-friendly DX toolkit for Flutter.
library;

// Extensions carried forward from 0.1.x. The deprecated members that used to
// sit beside these were removed in 2.0.
export 'src/conditional_extensions.dart';
export 'src/spacing_extensions.dart';
export 'src/text_extensions.dart';
export 'src/widget_extensions.dart';
export 'src/iterable_widget_extensions.dart';

// Marker annotations.
export 'src/annotations/responsive_view.dart';
export 'src/annotations/design_system_component.dart';

// Responsive infrastructure.
export 'src/responsive/window_size.dart';
export 'src/responsive/window_size_breakpoints.dart';
export 'src/responsive/responsive_model.dart';
export 'src/responsive/responsive_scope.dart';
export 'src/responsive/constraint_scope.dart';
export 'src/responsive/responsive_grid.dart';
export 'src/responsive/two_pane.dart';
export 'src/responsive/responsive_context.dart';
export 'src/responsive/responsive.dart';
export 'src/responsive/responsive_visibility.dart';
export 'src/responsive/responsive_widget.dart';

// Styling extensions.
export 'src/styling/widget_sizing_extensions.dart';
export 'src/styling/text_styling_extensions.dart';
export 'src/styling/widget_decoration_extensions.dart';

// Functional conditional extensions.
export 'src/conditional/functional_conditional_extensions.dart';

// Design system (tokens + component catalog).
export 'src/design_system/design_tokens.dart';
export 'src/design_system/design_system_catalog.dart';
