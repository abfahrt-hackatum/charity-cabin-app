export interface Account {
  id: string;
  name: string;
  email: string;
  role: string;
  ngoId: string | null;
  onboarded: boolean;
}

export interface Session {
  user: Account;
  expiresAt: string;
}

export interface Credentials {
  email: string;
  password: string;
}

export interface Registration {
  name: string;
  email: string;
  password: string;
}

export interface LoginResult extends Session {
  token: string;
}

export interface Health {
  status: string;
}
