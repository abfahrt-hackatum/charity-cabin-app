export class Theme {
  static readonly cream: string = '#FFF7EC';
  static readonly paper: string = '#FFFDF8';
  static readonly cocoa: string = '#4A2F22';
  static readonly muted: string = '#765441';
  static readonly clay: string = '#A94D34';
  static readonly clayShadow: string = '#7D3927';
  static readonly border: string = '#E9D4BC';
  static readonly sand: string = '#F5DFC2';
  static readonly sage: string = '#356953';
  static readonly sageTint: string = '#E6EFE6';
  static readonly gold: string = '#E9A632';
  static readonly headingFont: string = 'CabinFredoka';
  static readonly bodyFont: string = 'CabinNunito';
  static readonly boldFont: string = 'CabinNunitoBold';
}

export function euros(cents: number): string {
  return '€' + (cents / 100).toFixed(cents % 100 === 0 ? 0 : 2);
}

export function percent(value: number): string {
  return String(Math.round(value * 10) / 10) + '%';
}
