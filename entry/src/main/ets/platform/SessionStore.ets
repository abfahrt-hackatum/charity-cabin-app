import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { asset } from '@kit.AssetStoreKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { preferences } from '@kit.ArkData';
import { DEFAULT_ORIGIN } from '../services/ApiClient';

const ALIAS: Uint8Array = new util.TextEncoder().encodeInto('charity-cabin-session-v1');
const NOT_FOUND: number = 24000002;

interface StoredSession {
  origin: string;
  token: string;
}

export class SessionStore {
  private settings: preferences.Preferences;

  constructor(context: common.UIAbilityContext) {
    this.settings = preferences.getPreferencesSync(context, { name: 'charity_cabin_settings' });
  }

  origin(): string {
    try {
      return this.settings.getSync('origin', DEFAULT_ORIGIN) as string;
    } catch (_) {
      return DEFAULT_ORIGIN;
    }
  }

  async setOrigin(origin: string): Promise<void> {
    try {
      this.settings.putSync('origin', origin);
      await this.settings.flush();
    } catch (_) {
      throw new Error('Could not save the server address.');
    }
  }

  async load(origin: string): Promise<string> {
    const query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, ALIAS);
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    try {
      const entries = await asset.query(query);
      if (entries.length === 0) {
        return '';
      }
      const secret = entries[0].get(asset.Tag.SECRET) as Uint8Array;
      const stored = JSON.parse(util.TextDecoder.create('utf-8').decodeToString(secret)) as StoredSession;
      return stored.origin === origin ? stored.token : '';
    } catch (error) {
      if ((error as BusinessError).code === NOT_FOUND) {
        return '';
      }
      throw new Error('Could not read the secure session.');
    }
  }

  async save(origin: string, token: string): Promise<void> {
    const value: StoredSession = { origin: origin, token: token };
    const attributes: asset.AssetMap = new Map();
    attributes.set(asset.Tag.ALIAS, ALIAS);
    attributes.set(asset.Tag.SECRET, new util.TextEncoder().encodeInto(JSON.stringify(value)));
    attributes.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
    attributes.set(asset.Tag.CONFLICT_RESOLUTION, asset.ConflictResolution.OVERWRITE);
    try {
      await asset.add(attributes);
    } catch (_) {
      throw new Error('Could not save the secure session.');
    }
  }

  async clear(): Promise<void> {
    const query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, ALIAS);
    try {
      await asset.remove(query);
    } catch (error) {
      if ((error as BusinessError).code !== NOT_FOUND) {
        throw new Error('Could not remove the secure session.');
      }
    }
  }
}
