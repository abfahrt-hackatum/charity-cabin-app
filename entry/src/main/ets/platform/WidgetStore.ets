import { Context } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

const STORE_NAME: string = 'charity_cabin_widget';
const FORMS_KEY: string = 'formIds';
function store(context: Context): preferences.Preferences {
  return preferences.getPreferencesSync(context, { name: STORE_NAME });
}

export function formIds(context: Context): string[] {
  try {
    const raw = store(context).getSync(FORMS_KEY, '[]') as string;
    const parsed = JSON.parse(raw) as string[];
    return Array.isArray(parsed) ? parsed.filter((id: string) => typeof id === 'string' && id.length > 0) : [];
  } catch (_) {
    return [];
  }
}

async function saveFormIds(context: Context, ids: string[]): Promise<void> {
  const settings = store(context);
  settings.putSync(FORMS_KEY, JSON.stringify(ids));
  await settings.flush();
}

export async function addFormId(context: Context, formId: string): Promise<void> {
  if (!formId) {
    return;
  }
  const ids = formIds(context);
  if (!ids.includes(formId)) {
    ids.push(formId);
    await saveFormIds(context, ids);
  }
}

export async function removeFormId(context: Context, formId: string): Promise<void> {
  const ids = formIds(context).filter((id: string) => id !== formId);
  await saveFormIds(context, ids);
}
