export interface Mapping {
  column: string;
  label: string;
  known_token: string[];
  format: string;
}

export interface Header {
  column: string;
  mapping: Mapping;
  samples: string[];
}
