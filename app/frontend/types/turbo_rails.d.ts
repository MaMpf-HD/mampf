/** turbo-rails ships no types, so this declares what the TypeScript uses. */
declare module "@hotwired/turbo-rails" {
  export const Turbo: {
    visit(location: string): void;
  };
}
