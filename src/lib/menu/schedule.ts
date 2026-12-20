export type WeeklyPeriod = {
  day_of_week: number;
  opens_at: string;
  closes_at: string;
};

const weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

function minutes(time: string) {
  const [hour, minute] = time.split(":").map(Number);
  return hour * 60 + minute;
}

export function menuIsAvailable(periods: WeeklyPeriod[], timeZone: string | null, now = new Date()) {
  if (periods.length === 0) return true;
  if (!timeZone) return false;

  let parts: Intl.DateTimeFormatPart[];
  try {
    parts = new Intl.DateTimeFormat("en-US", {
      timeZone,
      weekday: "short",
      hour: "2-digit",
      minute: "2-digit",
      hourCycle: "h23",
    }).formatToParts(now);
  } catch (error) {
    if (error instanceof RangeError) return false;
    throw error;
  }

  const day = weekdays.indexOf(parts.find((part) => part.type === "weekday")?.value ?? "");
  const current = Number(parts.find((part) => part.type === "hour")?.value) * 60
    + Number(parts.find((part) => part.type === "minute")?.value);
  const yesterday = (day + 6) % 7;

  return periods.some((period) => {
    const opens = minutes(period.opens_at);
    const closes = minutes(period.closes_at);

    if (opens < closes) return period.day_of_week === day && current >= opens && current < closes;

    return (period.day_of_week === day && current >= opens)
      || (period.day_of_week === yesterday && current < closes);
  });
}
