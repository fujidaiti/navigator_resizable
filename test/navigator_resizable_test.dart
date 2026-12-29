import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:navigator_resizable/src/navigator_resizable.dart';
import 'package:navigator_resizable/src/resizable_navigator_routes.dart';

import 'src/matchers.dart';
import 'src/widget_tester_x.dart';

void main() {
  group('Size transition test with imperative navigator API', () {
    ({
      GlobalKey<NavigatorState> navigatorKey,
      RenderBox Function(WidgetTester) getBox,
      Widget testWidget,
    })
    boilerplate({
      Curve interpolationCurve = Curves.easeInOut,
    }) {
      final navigatorKey = GlobalKey<NavigatorState>();
      final navigatorResizableKey = UniqueKey();
      final routes = {
        'a': () => const _TestRouteWidget(initialSize: Size(100, 200)),
        'b': () => const _TestRouteWidget(initialSize: Size(200, 300)),
        'c': () => const _TestRouteWidget(initialSize: Size(150, 250)),
      };
      final testWidget = MaterialApp(
        home: Align(
          alignment: Alignment.center,
          child: NavigatorResizable(
            key: navigatorResizableKey,
            interpolationCurve: interpolationCurve,
            child: Navigator(
              key: navigatorKey,
              initialRoute: 'a',
              onGenerateRoute: (settings) {
                return ResizablePageRouteBuilder(
                  settings: settings,
                  transitionDuration: const Duration(milliseconds: 300),
                  pageBuilder: (_, _, _) => routes[settings.name]!(),
                  transitionsBuilder: _testTransitionsBuilder,
                );
              },
            ),
          ),
        ),
      );

      RenderBox getBox(WidgetTester tester) {
        return tester.renderObject(find.byKey(navigatorResizableKey));
      }

      return (
        navigatorKey: navigatorKey,
        getBox: getBox,
        testWidget: testWidget,
      );
    }

    testWidgets('After initial build', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      expect(env.getBox(tester).size, const Size(100, 200));
    });

    testWidgets('When pushing a new route', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      await tester.pump();
      expect(env.getBox(tester).size, const Size(100, 200));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(100, 200),
          const Size(200, 300),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(200, 300));
    });

    testWidgets('When pushing multiple routes simultaneously', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      env.navigatorKey.currentState!.pushNamed('c');
      await tester.pump();
      expect(env.getBox(tester).size, const Size(100, 200));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(100, 200),
          const Size(150, 250),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(150, 250));
    });

    testWidgets('When popping a route', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      await tester.pumpAndSettle();
      env.navigatorKey.currentState!.pop();
      await tester.pump();
      expect(env.getBox(tester).size, const Size(200, 300));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(200, 300),
          const Size(100, 200),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(100, 200));
    });

    testWidgets('When popping multiple routes simultaneously', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      env.navigatorKey.currentState!.pushNamed('c');
      await tester.pumpAndSettle();
      env.navigatorKey.currentState!.popUntil((r) => r.isFirst);
      await tester.pump();
      expect(env.getBox(tester).size, const Size(150, 250));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(150, 250),
          const Size(100, 200),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(100, 200));
    });

    testWidgets(
      'When pushing a route and reverting in mid-transition',
      (tester) async {
        final env = boilerplate(interpolationCurve: Curves.linear);
        await tester.pumpWidget(env.testWidget);
        // Push b and forward the transition.
        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pump();
        expect(env.getBox(tester).size, const Size(100, 200));
        await tester.pump(const Duration(milliseconds: 150));
        expect(env.getBox(tester).size, const Size(150, 250));

        // Pop b in the middle of the transition.
        env.navigatorKey.currentState!.pop();
        await tester.pump();
        expect(env.getBox(tester).size, const Size(150, 250));
        await tester.pump(const Duration(milliseconds: 30));
        expect(env.getBox(tester).size, const Size(140, 240));
        await tester.pump(const Duration(milliseconds: 30));
        expect(env.getBox(tester).size, const Size(130, 230));
        await tester.pump(const Duration(milliseconds: 30));
        expect(env.getBox(tester).size, const Size(120, 220));
        await tester.pump(const Duration(milliseconds: 30));
        expect(env.getBox(tester).size, const Size(110, 210));
        await tester.pumpAndSettle();
        expect(env.getBox(tester).size, const Size(100, 200));
      },
    );

    testWidgets(
      'When pushing a route without animation in mid-transition',
      (tester) async {
        final env = boilerplate(interpolationCurve: Curves.linear);
        await tester.pumpWidget(env.testWidget);
        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(env.getBox(tester).size, const Size(150, 250));

        env.navigatorKey.currentState!.push(
          ResizablePageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (_, _, _) =>
                const _TestRouteWidget(initialSize: Size(300, 400)),
            transitionsBuilder: _testTransitionsBuilder,
          ),
        );
        await tester.pump();
        expect(env.getBox(tester).size, const Size(300, 400));

        await tester.pumpAndSettle();
        expect(
          env.getBox(tester).size,
          const Size(300, 400),
          reason: 'The interrupted transition should not affect the size.',
        );
      },
    );

    testWidgets(
      'When opening and closing a route without animation during a pop',
      (tester) async {
        final env = boilerplate(interpolationCurve: Curves.linear);
        await tester.pumpWidget(env.testWidget);
        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pumpAndSettle();
        env.navigatorKey.currentState!.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(env.getBox(tester).size, const Size(180, 280));

        env.navigatorKey.currentState!.push(
          ResizablePageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (_, _, _) =>
                const _TestRouteWidget(initialSize: Size(300, 400)),
            transitionsBuilder: _testTransitionsBuilder,
          ),
        );
        await tester.pump();
        expect(env.getBox(tester).size, const Size(300, 400));

        env.navigatorKey.currentState!.pop();
        await tester.pump();
        expect(
          env.getBox(tester).size,
          const Size(100, 200),
          reason:
              'The size should fit the current route even if the exit '
              'transition of b is still running.',
        );
      },
    );

    testWidgets(
      'When pushing and popping a route in the same frame in mid-transition',
      (tester) async {
        final env = boilerplate(interpolationCurve: Curves.linear);
        await tester.pumpWidget(env.testWidget);
        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(env.getBox(tester).size, const Size(150, 250));

        env.navigatorKey.currentState!.pushNamed('c');
        env.navigatorKey.currentState!.pop();
        await tester.pump();
        expect(env.getBox(tester).size, const Size(200, 300));
      },
    );

    testWidgets(
      'When pushing a route without ObservableRouteMixin',
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);
        env.navigatorKey.currentState!.push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 300),
            pageBuilder: (_, _, _) =>
                const _TestRouteWidget(initialSize: Size(200, 300)),
          ),
        );
        await tester.pumpAndSettle();
        expect(env.getBox(tester).size, const Size(200, 300));

        env.navigatorKey.currentState!.pop();
        await tester.pumpAndSettle();
        expect(env.getBox(tester).size, const Size(100, 200));
      },
    );

    testWidgets('When replacing the current route', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      await tester.pumpAndSettle();
      env.navigatorKey.currentState!.pushReplacementNamed('c');
      expect(env.getBox(tester).size, const Size(200, 300));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(200, 300),
          const Size(150, 250),
          Curves.easeInOut.transform(progress),
        )!;
      }

      // Not sure why, but without this pump, the animation gets stuck at
      // value=0.0 even when we advance the clock 75ms in the subsequent pump.
      await tester.pump(Duration.zero);

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(150, 250));
    });

    testWidgets('When replacing a route with Navigator.replace', (
      tester,
    ) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(200, 300));

      final routeB = env.navigatorKey.currentState!.currentRoute;
      final navigator = env.navigatorKey.currentState!;
      final newRoute = ResizablePageRouteBuilder(
        settings: const RouteSettings(name: 'c'),
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) =>
            const _TestRouteWidget(initialSize: Size(150, 250)),
        transitionsBuilder: _testTransitionsBuilder,
      );
      navigator.replace(oldRoute: routeB, newRoute: newRoute);

      await tester.pump();
      expect(
        env.getBox(tester).size,
        const Size(150, 250),
        reason:
            'The size should immediately change to the new route '
            'without animation.',
      );
      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(150, 250));
    });
  });

  group('NavigatorSizeTransition', () {
    ({
      GlobalKey<NavigatorState> navigatorKey,
      NavigatorSizeTransition Function() getTransition,
      Widget testWidget,
    })
    boilerplate() {
      final navigatorKey = GlobalKey<NavigatorState>();
      final routes = {
        'a': const Size(100, 200),
        'b': const Size(200, 300),
      };
      final testWidget = MaterialApp(
        home: Center(
          child: NavigatorResizable(
            interpolationCurve: Curves.easeIn,
            child: Navigator(
              key: navigatorKey,
              initialRoute: 'a',
              onGenerateRoute: (settings) => ResizablePageRouteBuilder(
                settings: settings,
                transitionDuration: const Duration(milliseconds: 300),
                pageBuilder: (_, _, _) =>
                    _TestRouteWidget(initialSize: routes[settings.name]!),
                transitionsBuilder: _testTransitionsBuilder,
              ),
            ),
          ),
        ),
      );

      return (
        navigatorKey: navigatorKey,
        getTransition: () =>
            NavigatorSizeTransition.of(navigatorKey.currentContext!)!,
        testWidget: testWidget,
      );
    }

    testWidgets('When no transition is running', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      expect(env.getTransition().progress, 1);
      expect(env.getTransition().size, const Size(100, 200));
      expect(env.getTransition().targetSize, const Size(100, 200));
    });

    testWidgets('When pushing a route', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      expect(env.getTransition().progress, 0);
      expect(env.getTransition().targetSize, isNull);

      await tester.pump();
      expect(env.getTransition().progress, 0);
      expect(env.getTransition().size, const Size(100, 200));
      expect(env.getTransition().targetSize, const Size(200, 300));

      await tester.pump(const Duration(milliseconds: 150));
      final progress = Curves.easeIn.transform(0.5);
      expect(env.getTransition().progress, progress);
      expect(
        env.getTransition().size,
        Size.lerp(const Size(100, 200), const Size(200, 300), progress),
      );
      expect(env.getTransition().targetSize, const Size(200, 300));

      await tester.pumpAndSettle();
      expect(env.getTransition().progress, 1);
      expect(env.getTransition().size, const Size(200, 300));
      expect(env.getTransition().targetSize, const Size(200, 300));
    });

    testWidgets('When popping a route', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      await tester.pumpAndSettle();

      env.navigatorKey.currentState!.pop();
      await tester.pump();
      expect(env.getTransition().progress, 0);
      expect(env.getTransition().size, const Size(200, 300));
      expect(env.getTransition().targetSize, const Size(100, 200));

      await tester.pump(const Duration(milliseconds: 150));
      final progress = 1 - Curves.easeIn.transform(0.5);
      expect(env.getTransition().progress, progress);
      expect(
        env.getTransition().size,
        Size.lerp(const Size(200, 300), const Size(100, 200), progress),
      );

      await tester.pumpAndSettle();
      expect(env.getTransition().progress, 1);
      expect(env.getTransition().size, const Size(100, 200));
      expect(env.getTransition().targetSize, const Size(100, 200));
    });

    testWidgets('When popping a route in the middle of a push', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      env.navigatorKey.currentState!.pushNamed('b');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final sizeBeforePop = env.getTransition().size;

      env.navigatorKey.currentState!.pop();
      await tester.pump();
      expect(env.getTransition().progress, 0);
      expect(env.getTransition().size, sizeBeforePop);
      expect(env.getTransition().targetSize, const Size(100, 200));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getTransition().progress, moreOrLessEquals(0.5));

      await tester.pumpAndSettle();
      expect(env.getTransition().progress, 1);
      expect(env.getTransition().size, const Size(100, 200));
    });

    testWidgets('Notifies the listeners of the progress', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      final progressHistory = <double>[];
      env.getTransition().addListener(() {
        progressHistory.add(env.getTransition().progress);
      });

      env.navigatorKey.currentState!.pushNamed('b');
      await tester.pump();
      progressHistory.clear();
      await tester.pump(const Duration(milliseconds: 150));
      expect(progressHistory, [Curves.easeIn.transform(0.5)]);

      await tester.pump(const Duration(milliseconds: 150));
      expect(progressHistory, [Curves.easeIn.transform(0.5), 1]);
    });
  });

  group('iOS swipe back gesture test with imperative navigator API', () {
    ({
      GlobalKey<NavigatorState> navigatorKey,
      RenderBox Function(WidgetTester) getBox,
      Widget testWidget,
    })
    boilerplate() {
      final navigatorKey = GlobalKey<NavigatorState>();
      final navigatorResizableKey = UniqueKey();
      final routes = {
        'a': () => const _TestRouteWidget(initialSize: Size(100, 200)),
        'b': () => const _TestRouteWidget(initialSize: Size(200, 300)),
      };
      final testWidget = MaterialApp(
        home: Align(
          alignment: Alignment.center,
          child: NavigatorResizable(
            key: navigatorResizableKey,
            child: Navigator(
              key: navigatorKey,
              initialRoute: 'a',
              onGenerateRoute: (settings) {
                return ResizableMaterialPageRoute(
                  settings: settings,
                  builder: (_) => routes[settings.name]!(),
                );
              },
            ),
          ),
        ),
      );

      RenderBox getBox(WidgetTester tester) {
        return tester.renderObject(find.byKey(navigatorResizableKey));
      }

      return (
        navigatorKey: navigatorKey,
        getBox: getBox,
        testWidget: testWidget,
      );
    }

    testWidgets(
      'When iOS swipe back gesture is performed',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);

        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pumpAndSettle();

        final transitionProgress =
            env.navigatorKey.currentState!.currentRoute.animation!;

        // Start a swipe back gesture.
        final gesture = await tester.startGesture(const Offset(300, 300));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        // The iOS's back gesture computes progress from navigator's width,
        // which equals the with of the current route b (200). For example,
        // the previous drag delta is 20, so the expected transition progress
        // is 1 - (20 / 200) = 0.9.
        expect(transitionProgress.value, moreOrLessEquals(0.9));
        expect(env.getBox(tester).size, const Size(190, 290));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.8));
        expect(env.getBox(tester).size, const Size(180, 280));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.7));
        expect(env.getBox(tester).size, const Size(170, 270));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.6));
        expect(env.getBox(tester).size, const Size(160, 260));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.5));
        expect(env.getBox(tester).size, const Size(150, 250));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.4));
        expect(env.getBox(tester).size, const Size(140, 240));

        await gesture.up();
        await tester.pumpAndSettle();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isFalse);
        expect(env.getBox(tester).size, const Size(100, 200));
      },
    );

    testWidgets(
      'When iOS swipe back gesture is canceled',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);

        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pumpAndSettle();

        final transitionProgress =
            env.navigatorKey.currentState!.currentRoute.animation!;

        // Start a swipe back gesture.
        final gesture = await tester.startGesture(const Offset(300, 300));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(transitionProgress.value, moreOrLessEquals(0.9));
        expect(env.getBox(tester).size, const Size(190, 290));

        await gesture.up();
        await tester.pumpAndSettle();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isFalse);
        expect(env.getBox(tester).size, const Size(200, 300));
      },
    );

    testWidgets(
      'NavigatorSizeTransition follows iOS swipe back gesture',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);
        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pumpAndSettle();
        final transition = NavigatorSizeTransition.of(
          env.navigatorKey.currentContext!,
        )!;

        final gesture = await tester.startGesture(const Offset(300, 300));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transition.progress, moreOrLessEquals(0.1));
        expect(transition.targetSize, const Size(100, 200));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transition.progress, moreOrLessEquals(0.2));

        // Cancel the gesture.
        await gesture.moveBy(const Offset(-20, 0));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(env.navigatorKey.currentState!.currentRoute.settings.name, 'b');
        expect(transition.progress, 1);
        expect(transition.size, const Size(200, 300));
        expect(transition.targetSize, const Size(200, 300));
      },
    );

    testWidgets(
      'When iOS swipe back gesture is dragged to the end '
      'without lifting the finger',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);

        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pumpAndSettle();

        final transitionProgress =
            env.navigatorKey.currentState!.currentRoute.animation!;

        // Start a swipe back gesture.
        final gesture = await tester.startGesture(const Offset(300, 300));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(transitionProgress.value, moreOrLessEquals(0.9));
        expect(env.getBox(tester).size, const Size(190, 290));

        // Drag the finger until the transition progress reaches its end,
        // but do not lift the finger yet. The navigator's width is 200,
        // which equals the width of the current route b, so a drag delta
        // of 180 more is enough to complete the transition.
        await gesture.moveBy(const Offset(180, 0));
        await tester.pump();
        expect(transitionProgress.value, isZero);
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(env.getBox(tester).size, const Size(100, 200));

        // End the swipe back gesture.
        await gesture.up();
        await tester.pumpAndSettle();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isFalse);
        expect(env.getBox(tester).size, const Size(100, 200));
      },
    );

    testWidgets(
      'When iOS swipe back gesture is dragged to the end and then back '
      'to the start without lifting the finger',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);

        env.navigatorKey.currentState!.pushNamed('b');
        await tester.pumpAndSettle();

        final transitionProgress =
            env.navigatorKey.currentState!.currentRoute.animation!;

        // Start a swipe back gesture.
        final gesture = await tester.startGesture(const Offset(300, 300));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(transitionProgress.value, moreOrLessEquals(0.9));
        expect(env.getBox(tester).size, const Size(190, 290));

        // Drag the finger until the transition progress reaches its end,
        // but do not lift the finger yet.
        await gesture.moveBy(const Offset(180, 0));
        await tester.pump();
        expect(transitionProgress.value, isZero);
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(env.getBox(tester).size, const Size(100, 200));

        // Drag the finger back toward the start position.
        await gesture.moveBy(const Offset(-100, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.5));
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(env.getBox(tester).size, const Size(150, 250));

        // Drag the finger back to the start position, so that the
        // transition progress returns to its beginning.
        await gesture.moveBy(const Offset(-100, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(1.0));
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(env.getBox(tester).size, const Size(200, 300));

        // Lift the finger, which cancels the gesture.
        await gesture.up();
        await tester.pumpAndSettle();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isFalse);
        expect(env.getBox(tester).size, const Size(200, 300));
      },
    );
  });

  group(
    'Android predictive back gesture test with '
    'imperative navigator API and ResizableMaterialPageRoute',
    () {
      ({
        GlobalKey<NavigatorState> navigatorKey,
        Widget testWidget,
      })
      boilerplate() {
        final navigatorKey = GlobalKey<NavigatorState>();
        final navigatorResizableKey = UniqueKey();
        final routes = {
          'a': () => const _TestRouteWidget(initialSize: Size(100, 200)),
          'b': () => const _TestRouteWidget(initialSize: Size(200, 300)),
        };
        final testWidget = MaterialApp(
          home: Align(
            alignment: Alignment.center,
            child: NavigatorResizable(
              key: navigatorResizableKey,
              child: Navigator(
                key: navigatorKey,
                initialRoute: 'a',
                onGenerateRoute: (settings) {
                  return ResizableMaterialPageRoute(
                    settings: settings,
                    builder: (_) => routes[settings.name]!(),
                  );
                },
              ),
            ),
          ),
        );

        return (
          navigatorKey: navigatorKey,
          testWidget: testWidget,
        );
      }

      testWidgets(
        'When back gesture is performed',
        variant: TargetPlatformVariant.only(TargetPlatform.android),
        (tester) async {
          final env = boilerplate();
          await tester.pumpWidget(env.testWidget);

          env.navigatorKey.currentState!.pushNamed('b');
          await tester.pumpAndSettle();

          await tester.startAndroidBackGesture(
            touchOffset: [5.0, 300.0],
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          await tester.updateAndroidBackGestureProgress(
            x: 100.0,
            y: 300.0,
            progress: 0.3,
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
            reason:
                'With the default transition builder, '
                'predictive back gesture should not affect the size.',
          );

          await tester.updateAndroidBackGestureProgress(
            x: 200.0,
            y: 300.0,
            progress: 0.6,
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          final sizeHistory = <Size>[];

          await tester.commitAndroidBackGesture();
          await tester.pump();
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pump(const Duration(milliseconds: 50));
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pump(const Duration(milliseconds: 50));
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pump(const Duration(milliseconds: 50));
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pump(const Duration(milliseconds: 50));
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pumpAndSettle();
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);

          expect(sizeHistory.first, const Size(200, 300));
          expect(sizeHistory.last, const Size(100, 200));
          expect(
            sizeHistory.map((s) => s.width),
            isMonotonicallyDecreasing,
            reason:
                'After committing the back gesture, the size should animate to '
                'the target size just like a normal pop transition.',
          );
          expect(sizeHistory.map((s) => s.height), isMonotonicallyDecreasing);
        },
      );

      testWidgets(
        'When back gesture is canceled',
        variant: TargetPlatformVariant.only(TargetPlatform.android),
        (tester) async {
          final env = boilerplate();
          await tester.pumpWidget(env.testWidget);

          env.navigatorKey.currentState!.pushNamed('b');
          await tester.pumpAndSettle();

          await tester.startAndroidBackGesture(
            touchOffset: [5.0, 300.0],
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          await tester.updateAndroidBackGestureProgress(
            x: 100.0,
            y: 300.0,
            progress: 0.3,
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          await tester.cancelAndroidBackGesture();
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          await tester.pump(const Duration(milliseconds: 100));
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
            reason:
                'The size is already at the target size, '
                'no size animation should occur.',
          );

          await tester.pumpAndSettle();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );
        },
      );
    },
  );

  group('Size transition test with declarative navigator API', () {
    ({
      GlobalKey<NavigatorState> navigatorKey,
      RenderBox Function(WidgetTester) getBox,
      ValueSetter<String> setLocation,
      Widget testWidget,
    })
    boilerplate({
      String initialLocation = '/a',
      Curve interpolationCurve = Curves.easeInOut,
    }) {
      const pageA = ResizablePageRoutePageBuilder(
        name: 'a',
        key: ValueKey('a'),
        transitionDuration: Duration(milliseconds: 300),
        transitionsBuilder: _testTransitionsBuilder,
        child: _TestRouteWidget(initialSize: Size(100, 200)),
      );
      const pageB = ResizablePageRoutePageBuilder(
        name: 'b',
        key: ValueKey('b'),
        transitionDuration: Duration(milliseconds: 300),
        transitionsBuilder: _testTransitionsBuilder,
        child: _TestRouteWidget(initialSize: Size(200, 300)),
      );
      const pageC = ResizablePageRoutePageBuilder(
        name: 'c',
        key: ValueKey('c'),
        transitionDuration: Duration(milliseconds: 300),
        transitionsBuilder: _testTransitionsBuilder,
        child: _TestRouteWidget(initialSize: Size.infinite),
      );
      const pageD = ResizablePageRoutePageBuilder(
        name: 'd',
        key: ValueKey('d'),
        transitionDuration: Duration(milliseconds: 300),
        transitionsBuilder: _testTransitionsBuilder,
        child: _TestRouteWidget(initialSize: Size(300, 400)),
      );

      final navigatorKey = GlobalKey<NavigatorState>();
      final navigatorResizableKey = UniqueKey();

      var location = initialLocation;
      late StateSetter setStateFn;
      void setLocation(String newLocation) {
        location = newLocation;
        setStateFn(() {});
      }

      RenderBox getBox(WidgetTester tester) {
        return tester.renderObject(find.byKey(navigatorResizableKey));
      }

      final testWidget = MaterialApp(
        home: Center(
          child: NavigatorResizable(
            key: navigatorResizableKey,
            interpolationCurve: interpolationCurve,
            child: StatefulBuilder(
              builder: (_, setState) {
                setStateFn = setState;

                return Navigator(
                  key: navigatorKey,
                  onDidRemovePage: (page) {},
                  pages: switch (location) {
                    '/a' => [pageA],
                    '/a/b' => [pageA, pageB],
                    '/a/b/c' => [pageA, pageB, pageC],
                    '/d' => [pageD],
                    _ => throw StateError('Unknown location: $location'),
                  },
                );
              },
            ),
          ),
        ),
      );

      return (
        navigatorKey: navigatorKey,
        getBox: getBox,
        setLocation: setLocation,
        testWidget: testWidget,
      );
    }

    testWidgets('After initial build', (tester) async {
      final env = boilerplate();
      await tester.pumpWidget(env.testWidget);
      expect(env.getBox(tester).size, const Size(100, 200));
    });

    testWidgets('After initial build with multiple routes', (tester) async {
      final env = boilerplate(initialLocation: '/a/b/c');
      await tester.pumpWidget(env.testWidget);
      expect(env.getBox(tester).size, const Size(800, 600));
    });

    testWidgets('When pushing a new route', (tester) async {
      final env = boilerplate(interpolationCurve: Curves.easeInOut);
      await tester.pumpWidget(env.testWidget);
      env.setLocation('/a/b');
      await tester.pump();
      expect(env.getBox(tester).size, const Size(100, 200));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(100, 200),
          const Size(200, 300),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(200, 300));
    });

    testWidgets('When pushing multiple routes simultaneously', (tester) async {
      final env = boilerplate(interpolationCurve: Curves.easeInOut);
      await tester.pumpWidget(env.testWidget);
      env.setLocation('/a/b/c');
      await tester.pump();
      expect(env.getBox(tester).size, const Size(100, 200));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(100, 200),
          // The size of the page C should be the same as the screen size.
          const Size(800, 600),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(800, 600));
    });

    testWidgets(
      'When pushing a route and reverting in mid-transition',
      (tester) async {
        final env = boilerplate(interpolationCurve: Curves.linear);
        await tester.pumpWidget(env.testWidget);

        // Navigate to /a/b.
        env.setLocation('/a/b');
        await tester.pump();
        expect(env.getBox(tester).size, const Size(100, 200));
        await tester.pump(const Duration(milliseconds: 150));
        expect(env.getBox(tester).size, const Size(150, 250));

        // In the middle of the transition, return to /a.
        env.setLocation('/a');
        await tester.pump();
        expect(env.getBox(tester).size, const Size(150, 250));
        await tester.pump(const Duration(milliseconds: 30));
        expect(env.getBox(tester).size, const Size(140, 240));
        await tester.pump(const Duration(milliseconds: 30));
        expect(env.getBox(tester).size, const Size(130, 230));
        await tester.pump(const Duration(milliseconds: 30));
        expect(env.getBox(tester).size, const Size(120, 220));
        await tester.pump(const Duration(milliseconds: 30));
        expect(env.getBox(tester).size, const Size(110, 210));
        await tester.pumpAndSettle();
        expect(env.getBox(tester).size, const Size(100, 200));
      },
    );

    testWidgets(
      'Edge case: pop multiple pages during a push transition',
      (tester) async {
        final env = boilerplate(
          initialLocation: '/a/b',
          interpolationCurve: Curves.linear,
        );
        await tester.pumpWidget(env.testWidget);
        await tester.pumpAndSettle();
        expect(env.getBox(tester).size, const Size(200, 300));

        // Start navigating to /a/b/c and stop at 1/3 of the transition.
        env.setLocation('/a/b/c');
        await tester.pump(); // Required to kick off the animation clock.
        await tester.pump(const Duration(milliseconds: 100));
        final sizeBeforeCancel = env.getBox(tester).size;
        expect(
          sizeBeforeCancel,
          isNot(anyOf(const Size(200, 300), const Size(800, 600))),
          reason: 'The size should be in the middle of the transition.',
        );

        // Go back to /a. The page c is popped with its exit transition, while
        // the page b is removed without any transition.
        env.setLocation('/a');
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(
          env.getBox(tester).size,
          sizeBeforeCancel,
          reason:
              'The size must keep following the exit transition of c from '
              'where it currently is, instead of jumping to the size of a.',
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          env.getBox(tester).size,
          const Size(100, 200),
          reason:
              'The size should eventually settle to the size of the page a.',
        );
      },
    );

    testWidgets(
      'Edge case: pop a page during a multi-page push transition',
      (tester) async {
        final env = boilerplate(interpolationCurve: Curves.linear);
        await tester.pumpWidget(env.testWidget);
        expect(env.getBox(tester).size, const Size(100, 200));

        // Start navigating to /a/b/c and stop in the middle of the transition.
        env.setLocation('/a/b/c');
        await tester.pump(); // Required to kick off the animation clock.
        await tester.pump(const Duration(milliseconds: 100));
        final sizeBeforeCancel = env.getBox(tester).size;
        expect(
          sizeBeforeCancel,
          isNot(anyOf(const Size(100, 200), const Size(800, 600))),
          reason: 'The size should be in the middle of the transition.',
        );

        // In the middle of the transition, go back to /a/b.
        env.setLocation('/a/b');
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(
          env.getBox(tester).size,
          sizeBeforeCancel,
          reason:
              'The size must keep following the exit transition of c from '
              'where it currently is, instead of jumping to the size of b.',
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          env.getBox(tester).size,
          const Size(200, 300),
          reason:
              'The size should eventually settle to the size of the page b.',
        );
      },
    );

    testWidgets('When popping a route', (tester) async {
      final env = boilerplate(interpolationCurve: Curves.easeInOut);
      await tester.pumpWidget(env.testWidget);
      env.setLocation('/a/b');
      await tester.pumpAndSettle();
      env.setLocation('/a');
      await tester.pump();
      expect(env.getBox(tester).size, const Size(200, 300));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(200, 300),
          const Size(100, 200),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(100, 200));
    });

    testWidgets('When popping multiple routes simultaneously', (tester) async {
      final env = boilerplate(interpolationCurve: Curves.easeInOut);
      await tester.pumpWidget(env.testWidget);
      env.setLocation('/a/b/c');
      await tester.pumpAndSettle();
      env.setLocation('/a');
      await tester.pump();
      expect(
        env.getBox(tester).size,
        const Size(800, 600),
        reason: 'The size of the page C should be the same as the screen size.',
      );

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(800, 600),
          const Size(100, 200),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(100, 200));
    });

    testWidgets('When replacing the entire page stack', (tester) async {
      final env = boilerplate(interpolationCurve: Curves.easeInOut);
      await tester.pumpWidget(env.testWidget);
      env.setLocation('/d');
      await tester.pump();
      expect(env.getBox(tester).size, const Size(100, 200));

      Size interpolatedSize(double progress) {
        return Size.lerp(
          const Size(100, 200),
          const Size(300, 400),
          Curves.easeInOut.transform(progress),
        )!;
      }

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.25));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.5));

      await tester.pump(const Duration(milliseconds: 75));
      expect(env.getBox(tester).size, interpolatedSize(0.75));

      await tester.pumpAndSettle();
      expect(env.getBox(tester).size, const Size(300, 400));
    });

    testWidgets(
      'When replacing the entire page stack and reverting in mid-transition',
      (tester) async {
        final env = boilerplate(
          initialLocation: '/a/b',
          interpolationCurve: Curves.linear,
        );
        await tester.pumpWidget(env.testWidget);

        // Replace the page stack with /d.
        env.setLocation('/d');
        await tester.pump();
        expect(env.getBox(tester).size, const Size(200, 300));
        await tester.pump(const Duration(milliseconds: 150));
        expect(env.getBox(tester).size, const Size(250, 350));

        // In the middle of the transition, return to /a/b.
        env.setLocation('/a/b');
        await tester.pump();
        expect(env.getBox(tester).size, const Size(250, 350));
        await tester.pump(const Duration(milliseconds: 60));
        expect(env.getBox(tester).size, const Size(240, 340));
        await tester.pump(const Duration(milliseconds: 60));
        expect(env.getBox(tester).size, const Size(230, 330));
        await tester.pump(const Duration(milliseconds: 60));
        expect(env.getBox(tester).size, const Size(220, 320));
        await tester.pump(const Duration(milliseconds: 60));
        expect(env.getBox(tester).size, const Size(210, 310));
        await tester.pumpAndSettle();
        expect(env.getBox(tester).size, const Size(200, 300));
      },
    );
  });

  group('iOS swipe back gesture test with declarative navigator API', () {
    ({
      GlobalKey<NavigatorState> navigatorKey,
      RenderBox Function(WidgetTester) getBox,
      ValueSetter<String> setLocation,
      Widget testWidget,
    })
    boilerplate() {
      final navigatorKey = GlobalKey<NavigatorState>();
      final navigatorResizableKey = UniqueKey();
      const pageA = ResizableMaterialPage(
        name: 'a',
        key: ValueKey('a'),
        child: _TestRouteWidget(initialSize: Size(100, 200)),
      );
      const pageB = ResizableMaterialPage(
        name: 'b',
        key: ValueKey('b'),
        child: _TestRouteWidget(initialSize: Size(200, 300)),
      );

      var location = '/a';
      late StateSetter setStateFn;
      void setLocation(String newLocation) {
        location = newLocation;
        setStateFn(() {});
      }

      RenderBox getBox(WidgetTester tester) {
        return tester.renderObject(find.byKey(navigatorResizableKey));
      }

      final testWidget = MaterialApp(
        home: Center(
          child: NavigatorResizable(
            key: navigatorResizableKey,
            child: StatefulBuilder(
              builder: (_, setState) {
                setStateFn = setState;
                return Navigator(
                  key: navigatorKey,
                  onDidRemovePage: (page) {},
                  pages: switch (location) {
                    '/a' => [pageA],
                    '/a/b' => [pageA, pageB],
                    _ => throw StateError('Unknown location: $location'),
                  },
                );
              },
            ),
          ),
        ),
      );

      return (
        navigatorKey: navigatorKey,
        getBox: getBox,
        setLocation: setLocation,
        testWidget: testWidget,
      );
    }

    testWidgets(
      'When iOS swipe back gesture is performed',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);

        env.setLocation('/a/b');
        await tester.pumpAndSettle();

        final transitionProgress =
            env.navigatorKey.currentState!.currentRoute.animation!;

        // Start a swipe back gesture.
        final gesture = await tester.startGesture(const Offset(300, 300));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        // The iOS's back gesture computes progress from navigator's width,
        // which equals the with of the current route b (200). For example,
        // the previous drag delta is 20, so the expected transition progress
        // is 1 - (20 / 200) = 0.9.
        expect(transitionProgress.value, moreOrLessEquals(0.9));
        expect(env.getBox(tester).size, const Size(190, 290));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.8));
        expect(env.getBox(tester).size, const Size(180, 280));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.7));
        expect(env.getBox(tester).size, const Size(170, 270));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.6));
        expect(env.getBox(tester).size, const Size(160, 260));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.5));
        expect(env.getBox(tester).size, const Size(150, 250));

        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(transitionProgress.value, moreOrLessEquals(0.4));
        expect(env.getBox(tester).size, const Size(140, 240));

        await gesture.up();
        await tester.pumpAndSettle();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isFalse);
        expect(env.getBox(tester).size, const Size(100, 200));
      },
    );

    testWidgets(
      'When iOS swipe back gesture is canceled',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);

        env.setLocation('/a/b');
        await tester.pumpAndSettle();

        final transitionProgress =
            env.navigatorKey.currentState!.currentRoute.animation!;

        // Start a swipe back gesture.
        final gesture = await tester.startGesture(const Offset(300, 300));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isTrue);
        expect(transitionProgress.value, moreOrLessEquals(0.9));
        expect(env.getBox(tester).size, const Size(190, 290));

        await gesture.up();
        await tester.pumpAndSettle();
        expect(env.navigatorKey.currentState!.userGestureInProgress, isFalse);
        expect(env.getBox(tester).size, const Size(200, 300));
      },
    );
  });

  group(
    'Android predictive back gesture test with '
    'declarative navigator API and ResizableMaterialPage',
    () {
      ({
        GlobalKey<NavigatorState> navigatorKey,
        ValueSetter<String> setLocation,
        Widget testWidget,
      })
      boilerplate() {
        final navigatorKey = GlobalKey<NavigatorState>();
        final navigatorResizableKey = UniqueKey();
        const pageA = ResizableMaterialPage(
          name: 'a',
          key: ValueKey('a'),
          child: _TestRouteWidget(initialSize: Size(100, 200)),
        );
        const pageB = ResizableMaterialPage(
          name: 'b',
          key: ValueKey('b'),
          child: _TestRouteWidget(initialSize: Size(200, 300)),
        );

        var location = '/a';
        late StateSetter setStateFn;
        void setLocation(String newLocation) {
          location = newLocation;
          setStateFn(() {});
        }

        final testWidget = MaterialApp(
          home: Center(
            child: NavigatorResizable(
              key: navigatorResizableKey,
              child: StatefulBuilder(
                builder: (_, setState) {
                  setStateFn = setState;
                  return Navigator(
                    key: navigatorKey,
                    onDidRemovePage: (page) {},
                    pages: switch (location) {
                      '/a' => [pageA],
                      '/a/b' => [pageA, pageB],
                      _ => throw StateError('Unknown location: $location'),
                    },
                  );
                },
              ),
            ),
          ),
        );

        return (
          navigatorKey: navigatorKey,
          setLocation: setLocation,
          testWidget: testWidget,
        );
      }

      testWidgets(
        'When back gesture is performed',
        variant: TargetPlatformVariant.only(TargetPlatform.android),
        (tester) async {
          final env = boilerplate();
          await tester.pumpWidget(env.testWidget);

          env.setLocation('/a/b');
          await tester.pumpAndSettle();

          await tester.startAndroidBackGesture(
            touchOffset: [5.0, 300.0],
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          await tester.updateAndroidBackGestureProgress(
            x: 100.0,
            y: 300.0,
            progress: 0.3,
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
            reason:
                'With the default transition builder, '
                'predictive back gesture should not affect the size.',
          );

          await tester.updateAndroidBackGestureProgress(
            x: 200.0,
            y: 300.0,
            progress: 0.6,
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          final sizeHistory = <Size>[];

          await tester.commitAndroidBackGesture();
          await tester.pump();
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pump(const Duration(milliseconds: 50));
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pump(const Duration(milliseconds: 50));
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pump(const Duration(milliseconds: 50));
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pump(const Duration(milliseconds: 50));
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);
          await tester.pumpAndSettle();
          sizeHistory.add(tester.getRect(find.byType(NavigatorResizable)).size);

          expect(sizeHistory.first, const Size(200, 300));
          expect(sizeHistory.last, const Size(100, 200));
          expect(
            sizeHistory.map((s) => s.width),
            isMonotonicallyDecreasing,
            reason:
                'After committing the back gesture, the size should animate to '
                'the target size just like a normal pop transition.',
          );
          expect(sizeHistory.map((s) => s.height), isMonotonicallyDecreasing);
        },
      );

      testWidgets(
        'When back gesture is canceled',
        variant: TargetPlatformVariant.only(TargetPlatform.android),
        (tester) async {
          final env = boilerplate();
          await tester.pumpWidget(env.testWidget);

          env.setLocation('/a/b');
          await tester.pumpAndSettle();

          await tester.startAndroidBackGesture(
            touchOffset: [5.0, 300.0],
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          await tester.updateAndroidBackGestureProgress(
            x: 100.0,
            y: 300.0,
            progress: 0.3,
          );
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          await tester.cancelAndroidBackGesture();
          await tester.pump();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );

          await tester.pump(const Duration(milliseconds: 100));
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
            reason:
                'The size is already at the target size, '
                'no size animation should occur.',
          );

          await tester.pumpAndSettle();
          expect(
            tester.getRect(find.byType(NavigatorResizable)).size,
            const Size(200, 300),
          );
        },
      );
    },
  );

  group('Layout test', () {
    ({
      ValueGetter<Size> getBoxSize,
      ValueSetter<Size> setContentSize,
      Widget testWidget,
    })
    boilerplate({
      Size initialContentSize = const Size(100, 200),
      Widget Function(Widget)? builder,
    }) {
      final navigatorResizableKey = GlobalKey();
      final routeContentKey = GlobalKey<_TestRouteWidgetState>();

      Size getBoxSize() {
        return (navigatorResizableKey.currentContext!.findRenderObject()!
                as RenderBox)
            .size;
      }

      void setContentSize(Size size) {
        routeContentKey.currentState!.size = size;
      }

      final navigatorResizable = NavigatorResizable(
        key: navigatorResizableKey,
        child: Navigator(
          onGenerateInitialRoutes: (navigator, initialRoute) {
            return [
              ResizablePageRouteBuilder(
                settings: const RouteSettings(name: 'a'),
                pageBuilder: (_, _, _) => _TestRouteWidget(
                  key: routeContentKey,
                  initialSize: initialContentSize,
                ),
                transitionsBuilder: _testTransitionsBuilder,
              ),
            ];
          },
        ),
      );

      final testWidget = MaterialApp(
        home: switch (builder) {
          null => Center(
            child: navigatorResizable,
          ),
          final builder => builder(navigatorResizable),
        },
      );

      return (
        getBoxSize: getBoxSize,
        setContentSize: setContentSize,
        testWidget: testWidget,
      );
    }

    testWidgets(
      'When the content size of the current route changes',
      (tester) async {
        final env = boilerplate(initialContentSize: const Size(100, 200));
        await tester.pumpWidget(env.testWidget);
        expect(env.getBoxSize(), const Size(100, 200));

        // Make it bigger.
        env.setContentSize(const Size(200, 300));
        await tester.pump();
        expect(env.getBoxSize(), const Size(200, 300));

        // Make it smaller.
        env.setContentSize(const Size(50, 100));
        await tester.pump();
        expect(env.getBoxSize(), const Size(50, 100));
      },
    );

    testWidgets(
      'Route content is constrained by the parent constraints',
      (tester) async {
        final env = boilerplate(initialContentSize: Size.infinite);
        await tester.pumpWidget(env.testWidget);
        // Full screen size.
        expect(env.getBoxSize(), const Size(800, 600));
      },
    );

    testWidgets(
      'Throws assertion error when given tight constraint',
      (tester) async {
        final env = boilerplate(
          builder: (child) => ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: 600,
              maxWidth: 800,
            ),
            child: child,
          ),
        );
        final exceptions = <Object>[];
        final oldErrorHandler = FlutterError.onError;
        FlutterError.onError = (details) => exceptions.add(details.exception);
        await tester.pumpWidget(env.testWidget);
        FlutterError.onError = oldErrorHandler;

        expect(
          exceptions.firstOrNull,
          isAssertionError.having(
            (it) => it.message,
            'message',
            'The NavigatorResizable widget was given a tight constraint. '
                'This is not allowed because it needs to size itself '
                'to fit the current route content. Consider wrapping '
                'the NavigatorResizable with a widget that provides '
                'a non-tight constraint, such as Align or Center.\n'
                'The given constraint was: BoxConstraints(w=800.0, h=600.0), '
                'which was given by the parent: RenderConstrainedBox.',
          ),
        );
      },
    );

    testWidgets(
      'Throws assertion error when given unbounded constraint',
      (tester) async {
        final env = boilerplate(
          builder: (child) => Column(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [child],
          ),
        );
        final exceptions = <Object>[];
        final oldErrorHandler = FlutterError.onError;
        FlutterError.onError = (details) => exceptions.add(details.exception);
        await tester.pumpWidget(env.testWidget);
        FlutterError.onError = oldErrorHandler;

        expect(
          exceptions.firstOrNull,
          isAssertionError.having(
            (it) => it.message,
            'message',
            'The NavigatorResizable widget was given an unbounded '
                'constraint. '
                'This is not allowed because otherwise the routes within the '
                'underlying Navigator would not know their valid maximum size. '
                'This becomes especially problematic when a route specifies '
                'double.infinity for width or height to expand to '
                'the available space, which causes a layout error since '
                'the parent Navigator does not provide finite bounds.\n'
                'Make sure that NavigatorResizable is not wrapped in a widget '
                'that passes an unbounded constraint to its children, such as '
                'Column or Row. The given constraint was '
                'BoxConstraints(0.0<=w<=800.0, 0.0<=h<=Infinity), '
                'which was given by RenderFlex.',
          ),
        );
      },
    );
  });

  group('Hit testing', () {
    late bool isRouteContentTapped;
    late bool isBackgroundTapped;
    late Widget testWidget;

    setUp(() {
      isRouteContentTapped = false;
      isBackgroundTapped = false;

      testWidget = MaterialApp(
        home: GestureDetector(
          onTap: () => isBackgroundTapped = true,
          child: ColoredBox(
            // A non-transparent background is required to detect taps.
            color: Colors.white,
            child: Center(
              child: NavigatorResizable(
                child: Navigator(
                  onGenerateRoute: (settings) {
                    return ResizablePageRouteBuilder(
                      settings: settings,
                      transitionsBuilder: _testTransitionsBuilder,
                      pageBuilder: (_, _, _) => GestureDetector(
                        onTap: () => isRouteContentTapped = true,
                        child: const _TestRouteWidget(
                          initialSize: Size(200, 200),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
    });

    testWidgets(
      'Tap just inside top-left corner triggers route content tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        // We assume that the screen size is 800x600.
        await tester.tapAt(const Offset(400, 300));
        expect(isRouteContentTapped, isTrue);
        expect(isBackgroundTapped, isFalse);
      },
    );

    testWidgets(
      'Tap just inside top-left corner triggers route content tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        await tester.tapAt(const Offset(301, 201));
        expect(isRouteContentTapped, isTrue);
        expect(isBackgroundTapped, isFalse);
      },
    );

    testWidgets(
      'Tap just outside top-left corner triggers background tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        await tester.tapAt(const Offset(299, 199));
        expect(isRouteContentTapped, isFalse);
        expect(isBackgroundTapped, isTrue);
      },
    );

    testWidgets(
      'Tap just inside top-right corner triggers route content tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        await tester.tapAt(const Offset(499, 201));
        expect(isRouteContentTapped, isTrue);
        expect(isBackgroundTapped, isFalse);
      },
    );

    testWidgets(
      'Tap just outside top-right corner triggers background tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        await tester.tapAt(const Offset(501, 199));
        expect(isRouteContentTapped, isFalse);
        expect(isBackgroundTapped, isTrue);
      },
    );

    testWidgets(
      'Tap just inside bottom-left corner triggers route content tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        await tester.tapAt(const Offset(301, 399));
        expect(isRouteContentTapped, isTrue);
        expect(isBackgroundTapped, isFalse);
      },
    );

    testWidgets(
      'Tap just outside bottom-left corner triggers background tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        await tester.tapAt(const Offset(299, 401));
        expect(isRouteContentTapped, isFalse);
        expect(isBackgroundTapped, isTrue);
      },
    );

    testWidgets(
      'Tap just inside bottom-right corner triggers route content tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        await tester.tapAt(const Offset(499, 399));
        expect(isRouteContentTapped, isTrue);
        expect(isBackgroundTapped, isFalse);
      },
    );

    testWidgets(
      'Tap just outside bottom-right corner triggers background tap',
      (tester) async {
        await tester.pumpWidget(testWidget);
        await tester.tapAt(const Offset(501, 401));
        expect(isRouteContentTapped, isFalse);
        expect(isBackgroundTapped, isTrue);
      },
    );
  });

  group('Overlay compatibility test', () {
    Widget boilerplate(WidgetBuilder routeContentBuilder) {
      return MaterialApp(
        home: Align(
          alignment: Alignment.center,
          child: NavigatorResizable(
            child: Navigator(
              onGenerateRoute: (settings) {
                return ResizableMaterialPageRoute<void>(
                  settings: settings,
                  builder: routeContentBuilder,
                );
              },
            ),
          ),
        ),
      );
    }

    testWidgets('Inserting a plain OverlayEntry from a route', (tester) async {
      late BuildContext routeContentContext;
      await tester.pumpWidget(
        boilerplate((context) {
          routeContentContext = context;
          return const _TestRouteWidget(initialSize: Size(100, 200));
        }),
      );

      Overlay.of(routeContentContext).insert(
        OverlayEntry(
          builder: (_) => const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 10, height: 10),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('Showing an OverlayPortal from a route', (tester) async {
      final controller = OverlayPortalController();
      await tester.pumpWidget(
        boilerplate(
          (context) => SizedBox(
            width: 100,
            height: 200,
            child: OverlayPortal(
              controller: controller,
              overlayChildBuilder: (_) => const Align(
                alignment: Alignment.topLeft,
                child: SizedBox(width: 10, height: 10),
              ),
              child: const SizedBox.shrink(),
            ),
          ),
        ),
      );

      controller.show();
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('Showing a Tooltip from a route', (tester) async {
      await tester.pumpWidget(
        boilerplate(
          (context) => const SizedBox(
            width: 200,
            height: 200,
            child: Tooltip(
              message: 'tooltip message',
              child: Icon(Icons.info),
            ),
          ),
        ),
      );

      tester.state<TooltipState>(find.byType(Tooltip)).ensureTooltipVisible();
      await tester.pumpAndSettle();

      expect(find.text('tooltip message'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // Regression tests for https://github.com/fujidaiti/navigator_resizable/issues/76
  group('HeroController compatibility test', () {
    ({
      GlobalKey<NavigatorState> navigatorKey,
      ValueGetter<Size> getNavigatorSize,
      ValueGetter<Size> getBoxSize,
      Widget testWidget,
    })
    boilerplate() {
      final navigatorKey = GlobalKey<NavigatorState>();
      final navigatorResizableKey = GlobalKey();
      final testWidget = MaterialApp(
        home: Align(
          alignment: Alignment.bottomCenter,
          child: NavigatorResizable(
            key: navigatorResizableKey,
            child: HeroControllerScope(
              controller: MaterialApp.createMaterialHeroController(),
              child: Navigator(
                key: navigatorKey,
                onGenerateRoute: (_) => ResizableMaterialPageRoute<void>(
                  builder: (_) => const _TestRouteWidget(
                    initialSize: Size(100, 200),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      return (
        navigatorKey: navigatorKey,
        getNavigatorSize: () =>
            (navigatorKey.currentContext!.findRenderObject()! as RenderBox)
                .size,
        getBoxSize: () =>
            (navigatorResizableKey.currentContext!.findRenderObject()!
                    as RenderBox)
                .size,
        testWidget: testWidget,
      );
    }

    ResizableMaterialPageRoute<void> routeB() {
      return ResizableMaterialPageRoute<void>(
        builder: (_) => const _TestRouteWidget(initialSize: Size(200, 300)),
      );
    }

    testWidgets(
      'Navigator keeps its previous size while the pushed route is offstage',
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);
        expect(env.getNavigatorSize(), const Size(100, 200));

        env.navigatorKey.currentState!.push(routeB());
        // The HeroController puts the new route offstage in this frame.
        await tester.pump();
        expect(
          env.getNavigatorSize(),
          const Size(100, 200),
          reason:
              'Internal navigator should retain its previous size '
              'if the size-driven route is offstage',
        );
        expect(env.getBoxSize(), const Size(100, 200));

        // The new route goes back onstage in the next frame.
        await tester.pump(const Duration(milliseconds: 16));
        expect(env.getNavigatorSize(), const Size(200, 300));

        await tester.pumpAndSettle();
        expect(env.getNavigatorSize(), const Size(200, 300));
        expect(env.getBoxSize(), const Size(200, 300));
      },
    );

    testWidgets(
      'Navigator keeps its previous size while the replacing route is offstage',
      (tester) async {
        final env = boilerplate();
        await tester.pumpWidget(env.testWidget);
        expect(env.getNavigatorSize(), const Size(100, 200));

        env.navigatorKey.currentState!.pushReplacement(routeB());
        await tester.pump();
        expect(env.getNavigatorSize(), const Size(100, 200));
        expect(env.getBoxSize(), const Size(100, 200));

        await tester.pump(const Duration(milliseconds: 16));
        expect(env.getNavigatorSize(), const Size(200, 300));

        await tester.pumpAndSettle();
        expect(env.getNavigatorSize(), const Size(200, 300));
        expect(env.getBoxSize(), const Size(200, 300));
      },
    );
  });
}

class const _TestRouteWidget({
  super.key,
  required final Size initialSize,
}) extends StatefulWidget {
  @override
  State<_TestRouteWidget> createState() => _TestRouteWidgetState();
}

class _TestRouteWidgetState() extends State<_TestRouteWidget> {
  late Size _size;
  Size get size => _size;
  set size(Size value) {
    setState(() => _size = value);
  }

  @override
  void initState() {
    super.initState();
    _size = widget.initialSize;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      width: size.width,
      height: size.height,
    );
  }
}

extension on NavigatorState {
  ModalRoute<dynamic> get currentRoute {
    late ModalRoute<dynamic> result;
    popUntil((route) {
      result = route as ModalRoute<dynamic>;
      return true;
    });
    return result;
  }
}

Widget _testTransitionsBuilder(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  return FadeTransition(opacity: animation, child: child);
}
