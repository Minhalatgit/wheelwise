// The words of a push. The database stores no text and the app isn't running
// when a push is shown, so this is the one place outside the app that writes
// user-facing text (English only, like app_en.arb).

export interface PushText {
  title: string;
  body: string;
}

/** `null` for types that are not pushed. */
export function pushText(
  type: string,
  payload: Record<string, unknown>,
): PushText | null {
  const vehicle = typeof payload.vehicle_name === "string"
    ? payload.vehicle_name
    : "your vehicle";
  const number = (key: string): number | null =>
    typeof payload[key] === "number" ? payload[key] as number : null;

  switch (type) {
    case "oil_change_due": {
      const kmLeft = number("km_left");
      return {
        title: "Oil change coming up",
        body: kmLeft !== null && kmLeft > 0
          ? `${vehicle}: ${Math.round(kmLeft)} km left`
          : `${vehicle}: the oil change is due`,
      };
    }
    case "fuel_average_improved": {
      const average = number("km_per_litre");
      return {
        title: "Fuel average improved",
        body: average === null
          ? `${vehicle} is doing better than last month`
          : `${vehicle} is now at ${average.toFixed(1)} km/L`,
      };
    }
    case "monthly_summary":
      return {
        title: "Monthly summary ready",
        body: "See what you spent last month",
      };
    default:
      return null;
  }
}
