import { Want } from '@kit.AbilityKit';

const ROUTE_KEY: string = 'charitycabin.route';

/** Carries a notification/widget route from the ability into the UI page. */
export class RouteIntent {
  private static pending: string = '';

  static capture(want: Want): void {
    const route = want.parameters?.[ROUTE_KEY];
    if (typeof route === 'string' && route.length > 0) {
      RouteIntent.pending = route;
      return;
    }
    const nested = want.parameters?.['params'];
    if (typeof nested === 'string') {
      try {
        const parsed = JSON.parse(nested) as Record<string, Object>;
        const nestedRoute = parsed[ROUTE_KEY];
        if (typeof nestedRoute === 'string' && nestedRoute.length > 0) {
          RouteIntent.pending = nestedRoute;
        }
      } catch (_) {
        // Not a widget router payload.
      }
    }
  }

  static take(): string {
    const route = RouteIntent.pending;
    RouteIntent.pending = '';
    return route;
  }
}
