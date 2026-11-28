import { common } from '@kit.AbilityKit';
import { ApiError } from '../services/ApiClient';

export async function openWebLink(context: common.UIAbilityContext, url: string): Promise<void> {
  if (!/^https?:\/\/[^\s\\]+$/i.test(url)) {
    throw new ApiError(0, 'invalid_link', 'This web address is unavailable.');
  }
  try {
    await context.openLink(url, { appLinkingOnly: false });
  } catch (_) {
    throw new ApiError(0, 'no_browser', 'Could not open a browser on this device.');
  }
}

export async function openCheckout(context: common.UIAbilityContext, url: string): Promise<void> {
  if (!url.startsWith('https://checkout.stripe.com/') || /[\s\\]/.test(url)) {
    throw new ApiError(0, 'invalid_checkout', 'The server returned an invalid checkout link.');
  }
  await openWebLink(context, url);
}
