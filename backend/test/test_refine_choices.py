import importlib.util
from datetime import date
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('refine_choices', ROOT / 'backend/scripts/refine_choices.py')
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


def question(answer, prompt='In which year did this happen?', qid='fixture'):
    return dict(id=qid, prompt=prompt, choices=['Old A', answer, 'Old B', 'Old C'], correct=1)


class CloseChoicesTest(unittest.TestCase):
    def test_near_years_are_unique_and_deterministic(self):
        for answer in ['1951', '2007 BS', '464 CE', '249 BCE']:
            q = question(answer)
            choices = module.nearby_dates(q)
            self.assertEqual(choices, module.nearby_dates(q))
            self.assertEqual(len(set([answer, *choices])), 4)
            year = int(answer.split()[0])
            self.assertTrue(all(0 < abs(int(c.split()[0]) - year) <= 3 for c in choices))
            self.assertEqual(q['choices'][q['correct']], answer)

    def test_day_offsets_cross_month_year_and_leap_boundaries(self):
        for answer in ['1 January 2000', '29 February 2024', '31 December 2025']:
            q = question(answer, 'On which date did this happen?')
            base = module.FULL.fullmatch(answer)
            original = date(int(base[3]), module.MONTHS.index(base[2]) + 1, int(base[1]))
            for choice in module.nearby_dates(q):
                parsed = module.FULL.fullmatch(choice)
                shifted = date(int(parsed[3]), module.MONTHS.index(parsed[2]) + 1, int(parsed[1]))
                self.assertTrue(0 < abs((shifted - original).days) <= 3)

    def test_ranges_keep_the_same_duration(self):
        for choice in module.nearby_dates(question('1814-1816')):
            start, end = map(int, choice.split('-'))
            self.assertEqual(end - start, 2)

    def test_approximate_dates_and_non_dates_are_not_narrowed(self):
        self.assertIsNone(module.nearby_dates(question('563 BCE', 'By traditional dating, about which year?')))
        self.assertIsNone(module.nearby_dates(question('124', 'How many mother tongues were recorded?')))
        self.assertIsNone(module.nearby_dates(question('Chitwan', 'Which park was established first?')))

    def test_correct_date_is_not_always_chronologically_central(self):
        positions = set()
        for i in range(40):
            q = question('1951', qid=f'fixture-{i}')
            positions.add(sorted(['1951', *module.nearby_dates(q)]).index('1951'))
        self.assertEqual(positions, {0, 1, 2, 3})

    def test_date_translation_keeps_calendar_and_numbers(self):
        self.assertEqual(module.translate_date('20 September 2015'), '२० सेप्टेम्बर २०१५')
        self.assertEqual(module.translate_date('2007 BS'), '२००७ वि.सं.')
        self.assertEqual(module.translate_date('249 BCE'), '२४९ इसापूर्व')


if __name__ == '__main__':
    unittest.main()
