-- LIVE 2026-12-24 (user: "reduce the clicky with Levitation down to 5000 marks instead of the 50k"): Chronal Ascent Charm.
-- Shows once The Void's merchant lists reload. Undo: the same with 5000 and 50000 swapped.
UPDATE merchantlist SET alt_currency_cost = 5000 WHERE merchantid = 1210000 AND item = 810039 AND alt_currency_cost = 50000;
