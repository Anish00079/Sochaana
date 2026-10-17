export const MAX_QUESTIONS = 10;
export const PASS_MARK = 60;
export function roundResult(correct, total) {
  return {
    percentage: total ? Math.round(correct * 1000 / total) / 10 : 0,
    passMark: PASS_MARK,
    passed: total > 0 && correct * 100 >= total * PASS_MARK,
    correctToPass: Math.ceil(total * PASS_MARK / 100),
  };
}
