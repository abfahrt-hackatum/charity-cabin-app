import { http } from '@kit.NetworkKit';

export const DEFAULT_ORIGIN: string = 'https://feat-rest-api-charity-cabin.cloudflare-016.workers.dev';

interface ApiProblem {
  code: string;
  message: string;
}

interface ProblemResponse {
  error?: ApiProblem;
}

export class ApiError extends Error {
  status: number;
  code: string;

  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

export function backendOrigin(value: string): string {
  const origin = value.trim().replace(/\/+$/, '');
  const secure = /^https:\/\/[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?(?::[1-9][0-9]{0,4})?$/i;
  const local = /^http:\/\/(10\.0\.2\.2|127\.0\.0\.1|localhost)(?::[1-9][0-9]{0,4})?$/i;
  if (origin.length > 240 || (!secure.test(origin) && !local.test(origin))) {
    throw new ApiError(0, 'invalid_origin', 'Enter an HTTPS server origin or the local emulator address.');
  }
  const port = /:([0-9]+)$/.exec(origin);
  if (port && Number(port[1]) > 65535) {
    throw new ApiError(0, 'invalid_origin', 'The server port must be between 1 and 65535.');
  }
  return origin;
}

export class ApiClient {
  private origin: string;
  private token: string = '';

  constructor(origin: string = DEFAULT_ORIGIN) {
    this.origin = backendOrigin(origin);
  }

  setToken(token: string): void {
    this.token = token;
  }

  address(): string {
    return this.origin;
  }

  media(path: string | null | undefined): string {
    if (!path || !/^\/(cabin|ngos|media)\/[a-zA-Z0-9_./%~-]+$/.test(path) ||
      /(?:\/\.{1,2}(?:\/|$)|%2e|%2f|%5c)/i.test(path)) {
      return '';
    }
    return this.origin + path;
  }

  async mediaBytes(path: string): Promise<ArrayBuffer> {
    const url = this.media(path);
    if (!url) {
      throw new Error('Cabin media path is invalid.');
    }
    const request = http.createHttp();
    try {
      const reply = await request.request(url, {
        expectDataType: http.HttpDataType.ARRAY_BUFFER, usingProxy: false,
        maxRedirects: 0, connectTimeout: 6000, readTimeout: 9000
      });
      if (reply.responseCode !== 200 || !(reply.result instanceof ArrayBuffer)) {
        throw new Error('Cabin artwork could not load.');
      }
      return reply.result;
    } finally {
      request.destroy();
    }
  }

  async get<T>(path: string): Promise<T> {
    return this.decode<T>(await this.request(path, http.RequestMethod.GET));
  }

  async send<T>(path: string, method: http.RequestMethod, value: Object): Promise<T> {
    return this.decode<T>(await this.request(path, method, JSON.stringify(value)));
  }

  async sendForm<T>(path: string, method: http.RequestMethod, parts: http.MultiFormData[]): Promise<T> {
    return this.decode<T>(await this.request(path, method, undefined, parts));
  }

  async delete(path: string): Promise<void> {
    await this.request(path, http.RequestMethod.DELETE);
  }

  private decode<T>(value: string): T {
    try {
      return JSON.parse(value) as T;
    } catch (_) {
      throw new ApiError(0, 'invalid_response', 'The server returned an unreadable response. Try again.');
    }
  }

  private async request(path: string, method: http.RequestMethod, data?: string,
    parts?: http.MultiFormData[]): Promise<string> {
    const request = http.createHttp();
    const headers: Record<string, string> = { 'Accept': 'application/json' };
    if (method !== http.RequestMethod.GET) {
      headers['Origin'] = this.origin;
    }
    if (this.token) {
      headers['Authorization'] = 'Bearer ' + this.token;
    }
    const options: http.HttpRequestOptions = {
      method: method,
      header: headers,
      expectDataType: http.HttpDataType.STRING,
      usingCache: false,
      usingProxy: false,
      connectTimeout: 7000,
      readTimeout: 15000,
      maxRedirects: 0
    };
    if (parts) {
      headers['Content-Type'] = 'multipart/form-data';
      options.multiFormDataList = parts;
      options.readTimeout = 30000;
    } else if (data !== undefined) {
      headers['Content-Type'] = 'application/json';
      options.extraData = data;
    }

    let response: http.HttpResponse;
    try {
      response = await request.request(this.origin + '/api/v1' + path, options);
    } catch (_) {
      throw new ApiError(0, 'network_error', 'Could not reach Charity Cabin. Check your connection or server address.');
    } finally {
      request.destroy();
    }

    const body = typeof response.result === 'string' ? response.result : '';
    if (response.responseCode >= 200 && response.responseCode < 300) {
      return body;
    }
    if (body) {
      try {
        const parsed = JSON.parse(body) as ProblemResponse;
        if (parsed.error && typeof parsed.error.message === 'string') {
          throw new ApiError(response.responseCode, parsed.error.code, parsed.error.message);
        }
      } catch (error) {
        if (error instanceof ApiError) {
          throw error;
        }
      }
    }
    throw new ApiError(response.responseCode, 'server_error',
      response.responseCode === 401 ? 'Your session ended. Sign in again.' : 'Charity Cabin could not complete the request.');
  }
}

export function errorMessage(error: Error): string {
  return error instanceof ApiError ? error.message : 'Something went wrong. Please try again.';
}
