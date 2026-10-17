# Quiz calendar display

Question prompts, choices, explanations and fact notes are displayed with AD and
BS together in English and Nepali. The formatter runs after translation and only
on registered quiz content; stored question text, IDs, answer indexes and saved
progress are unchanged. Answer-review prefixes are handled in both languages.

Full Gregorian dates from 13 April 1913 through 2043 use the offline month table
from [nepali_utils](https://pub.dev/packages/nepali_utils). Conversion counts UTC
calendar days, without applying device time-zone offsets. The Constitution date
regression fixture, 20 September 2015 / 3 Ashwin 2072, is documented in
[Article 307 of the Constitution](https://ag.gov.np/files/Constitution-of-Nepal_2072_Eng_www.moljpa.gov_.npDate-72_11_16.pdf).

A year alone spans two years in the other calendar: `1951 AD / 2007–2008 BS`.
An older full date retains its original day and month and shows an approximate
BS year (`c.` / `करिब`), rather than inventing a historical BS month or day.
BCE dates and non-date quantities retain their original notation. Month/day
anniversaries without a year cannot be converted to a single fixed date.

Run `flutter test test/calendar_dates_test.dart test/language_test.dart` from
`mobile/` to check calendar boundaries, translated dates, quantities, answer
uniqueness throughout the bundled bank, narrow layout and language switching.
