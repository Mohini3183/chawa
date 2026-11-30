import { getGoogleAccessToken } from './firebaseAdmin';

export class FirestoreRestApi {
  private projectId: string;
  private token: string;

  constructor(projectId: string, token: string) {
    this.projectId = projectId;
    this.token = token;
  }

  static async create(clientEmail: string, privateKey: string, projectId: string): Promise<FirestoreRestApi> {
    const token = await getGoogleAccessToken(
      clientEmail,
      privateKey,
      [
        'https://www.googleapis.com/auth/datastore',
        'https://www.googleapis.com/auth/cloud-platform',
      ]
    );
    return new FirestoreRestApi(projectId, token);
  }

  private async fetch(url: string, init?: RequestInit): Promise<any> {
    const res = await fetch(`https://firestore.googleapis.com/v1/projects/${this.projectId}/databases/(default)/documents/${url}`, {
      ...init,
      headers: {
        ...init?.headers,
        Authorization: `Bearer ${this.token}`,
      },
    });
    const data = await res.json();
    if (!res.ok) {
      throw new Error(`Firestore API Error: ${res.status} ${JSON.stringify(data)}`);
    }
    return data;
  }

  async getDocument(path: string): Promise<any> {
    return this.fetch(path);
  }

  async runTransaction(writes: any[]): Promise<any> {
    // Filter out the synthetic __INCREMENT__ placeholder from fields;
    // real increments are in updateTransforms.
    const sanitisedWrites = writes.map((w: any) => {
      if (w.update?.fields) {
        const fields: Record<string, any> = {};
        for (const [k, v] of Object.entries(w.update.fields)) {
          // Skip any placeholder values that signal a transform should be used
          const anyV = v as any;
          if (anyV?.integerValue === '__INCREMENT__') continue;
          fields[k] = v;
        }
        return { ...w, update: { ...w.update, fields } };
      }
      return w;
    });
    return this.fetch(':commit', {
      method: 'POST',
      body: JSON.stringify({
        writes: sanitisedWrites,
      }),
    });
  }
}

// Helper to convert JS object to Firestore Value
export function toFirestoreValue(val: any): any {
  if (val === null) return { nullValue: null };
  if (typeof val === 'boolean') return { booleanValue: val };
  if (typeof val === 'number') {
    if (Number.isInteger(val)) return { integerValue: val.toString() };
    return { doubleValue: val };
  }
  if (typeof val === 'string') return { stringValue: val };
  if (Array.isArray(val)) return { arrayValue: { values: val.map(toFirestoreValue) } };
  if (val instanceof Date) return { timestampValue: val.toISOString() };
  if (typeof val === 'object') {
    const fields: any = {};
    for (const key of Object.keys(val)) {
      if (val[key] !== undefined) {
        fields[key] = toFirestoreValue(val[key]);
      }
    }
    return { mapValue: { fields } };
  }
  return { nullValue: null };
}

// Helper to convert Firestore Value to JS object
export function fromFirestoreValue(val: any): any {
  if (val.nullValue !== undefined) return null;
  if (val.booleanValue !== undefined) return val.booleanValue;
  if (val.integerValue !== undefined) return parseInt(val.integerValue, 10);
  if (val.doubleValue !== undefined) return val.doubleValue;
  if (val.stringValue !== undefined) return val.stringValue;
  if (val.timestampValue !== undefined) return new Date(val.timestampValue);
  if (val.arrayValue !== undefined) return (val.arrayValue.values || []).map(fromFirestoreValue);
  if (val.mapValue !== undefined) {
    const res: any = {};
    const fields = val.mapValue.fields || {};
    for (const key of Object.keys(fields)) {
      res[key] = fromFirestoreValue(fields[key]);
    }
    return res;
  }
  return null;
}
