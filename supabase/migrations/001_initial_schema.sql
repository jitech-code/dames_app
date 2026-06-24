-- ================================================================
-- DAMES FRANÇAISES — Migration Supabase (Livraison 2)
-- À exécuter dans : Supabase Dashboard > SQL Editor
-- ================================================================

-- Extension UUID
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ────────────────────────────────────────────────
-- TABLE: players
-- ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS players (
  id            UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  username      TEXT UNIQUE NOT NULL CHECK (char_length(username) BETWEEN 2 AND 20),
  wins          INTEGER DEFAULT 0 CHECK (wins >= 0),
  losses        INTEGER DEFAULT 0 CHECK (losses >= 0),
  draws         INTEGER DEFAULT 0 CHECK (draws >= 0),
  total_games   INTEGER DEFAULT 0 CHECK (total_games >= 0),
  win_rate      NUMERIC(5,2) DEFAULT 0.00,
  rank          INTEGER DEFAULT 0,
  created_at    TIMESTAMPTZ DEFAULT NOW(),
  last_seen_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ────────────────────────────────────────────────
-- TABLE: games
-- ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS games (
  id                UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  room_code         TEXT UNIQUE,
  player_white_id   UUID REFERENCES players(id) ON DELETE SET NULL,
  player_black_id   UUID REFERENCES players(id) ON DELETE SET NULL,
  status            TEXT DEFAULT 'waiting'
                      CHECK (status IN ('waiting','in_progress','finished','abandoned')),
  winner_id         UUID REFERENCES players(id) ON DELETE SET NULL,
  game_result       TEXT CHECK (game_result IN ('white_wins','black_wins','draw', NULL)),
  board_state       JSONB,
  current_player    INTEGER DEFAULT 1 CHECK (current_player IN (1,2)),
  move_count        INTEGER DEFAULT 0,
  mode              TEXT DEFAULT 'online' CHECK (mode IN ('local','ai','online')),
  created_at        TIMESTAMPTZ DEFAULT NOW(),
  updated_at        TIMESTAMPTZ DEFAULT NOW(),
  finished_at       TIMESTAMPTZ
);

-- ────────────────────────────────────────────────
-- TABLE: moves
-- ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS moves (
  id          UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  game_id     UUID REFERENCES games(id) ON DELETE CASCADE,
  player_id   UUID REFERENCES players(id) ON DELETE SET NULL,
  from_row    INTEGER NOT NULL CHECK (from_row BETWEEN 0 AND 9),
  from_col    INTEGER NOT NULL CHECK (from_col BETWEEN 0 AND 9),
  to_row      INTEGER NOT NULL CHECK (to_row BETWEEN 0 AND 9),
  to_col      INTEGER NOT NULL CHECK (to_col BETWEEN 0 AND 9),
  captures    JSONB DEFAULT '[]',
  move_number INTEGER NOT NULL,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ────────────────────────────────────────────────
-- INDEXES
-- ────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_players_wins     ON players(wins DESC);
CREATE INDEX IF NOT EXISTS idx_players_username ON players(username);
CREATE INDEX IF NOT EXISTS idx_games_room_code  ON games(room_code);
CREATE INDEX IF NOT EXISTS idx_games_status     ON games(status);
CREATE INDEX IF NOT EXISTS idx_moves_game_id    ON moves(game_id);

-- ────────────────────────────────────────────────
-- FUNCTION: update_win_rate
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION update_player_stats()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.total_games > 0 THEN
    NEW.win_rate := ROUND((NEW.wins::NUMERIC / NEW.total_games) * 100, 2);
  ELSE
    NEW.win_rate := 0;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_win_rate
  BEFORE INSERT OR UPDATE ON players
  FOR EACH ROW EXECUTE FUNCTION update_player_stats();

-- ────────────────────────────────────────────────
-- FUNCTION: update_games.updated_at
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION touch_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at := NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_games_updated_at
  BEFORE UPDATE ON games
  FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- ────────────────────────────────────────────────
-- FUNCTION: finalize_game (appeler après la fin de partie)
-- Met à jour les stats des deux joueurs atomiquement
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION finalize_game(
  p_game_id     UUID,
  p_winner_id   UUID,  -- NULL si match nul
  p_white_id    UUID,
  p_black_id    UUID,
  p_result      TEXT   -- 'white_wins' | 'black_wins' | 'draw'
)
RETURNS VOID AS $$
BEGIN
  -- Marquer la partie comme terminée
  UPDATE games SET
    status       = 'finished',
    winner_id    = p_winner_id,
    game_result  = p_result,
    finished_at  = NOW()
  WHERE id = p_game_id;

  -- Stats joueur blanc
  UPDATE players SET
    total_games = total_games + 1,
    wins        = wins   + CASE WHEN p_result = 'white_wins' THEN 1 ELSE 0 END,
    losses      = losses + CASE WHEN p_result = 'black_wins' THEN 1 ELSE 0 END,
    draws       = draws  + CASE WHEN p_result = 'draw'       THEN 1 ELSE 0 END,
    last_seen_at = NOW()
  WHERE id = p_white_id;

  -- Stats joueur noir
  UPDATE players SET
    total_games = total_games + 1,
    wins        = wins   + CASE WHEN p_result = 'black_wins' THEN 1 ELSE 0 END,
    losses      = losses + CASE WHEN p_result = 'white_wins' THEN 1 ELSE 0 END,
    draws       = draws  + CASE WHEN p_result = 'draw'       THEN 1 ELSE 0 END,
    last_seen_at = NOW()
  WHERE id = p_black_id;
END;
$$ LANGUAGE plpgsql;

-- ────────────────────────────────────────────────
-- ROW LEVEL SECURITY (RLS)
-- ────────────────────────────────────────────────
ALTER TABLE players ENABLE ROW LEVEL SECURITY;
ALTER TABLE games   ENABLE ROW LEVEL SECURITY;
ALTER TABLE moves   ENABLE ROW LEVEL SECURITY;

-- Players: lecture publique, écriture propre profil
CREATE POLICY "players_select_all" ON players FOR SELECT USING (true);
CREATE POLICY "players_insert"     ON players FOR INSERT WITH CHECK (true);
CREATE POLICY "players_update_own" ON players FOR UPDATE USING (true); -- à sécuriser avec auth en L4

-- Games: lecture publique
CREATE POLICY "games_select_all" ON games FOR SELECT USING (true);
CREATE POLICY "games_insert"     ON games FOR INSERT WITH CHECK (true);
CREATE POLICY "games_update"     ON games FOR UPDATE USING (true);

-- Moves: lecture publique, insertion libre
CREATE POLICY "moves_select_all" ON moves FOR SELECT USING (true);
CREATE POLICY "moves_insert"     ON moves FOR INSERT WITH CHECK (true);

-- ────────────────────────────────────────────────
-- REALTIME (activer dans Dashboard > Database > Replication)
-- ────────────────────────────────────────────────
-- Activer les publications pour le temps réel :
-- ALTER PUBLICATION supabase_realtime ADD TABLE games;
-- ALTER PUBLICATION supabase_realtime ADD TABLE moves;
-- ALTER PUBLICATION supabase_realtime ADD TABLE players;

-- ────────────────────────────────────────────────
-- DONNÉES DE TEST (optionnel, à supprimer en prod)
-- ────────────────────────────────────────────────
-- INSERT INTO players (username, wins, losses, draws, total_games) VALUES
--   ('Champion', 42, 8, 3, 53),
--   ('DamesKing', 35, 12, 5, 52),
--   ('QueenDiagonale', 28, 15, 7, 50);
