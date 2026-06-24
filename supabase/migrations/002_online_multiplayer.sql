-- ================================================================
-- DAMES FRANÇAISES — Migration Supabase (Livraison 4)
-- Multijoueur en ligne + Realtime + Stats finales
-- À exécuter APRÈS 001_initial_schema.sql
-- ================================================================

-- ────────────────────────────────────────────────
-- Mise à jour table games : ajout champs online
-- ────────────────────────────────────────────────
ALTER TABLE games
  ADD COLUMN IF NOT EXISTS board_state   JSONB,
  ADD COLUMN IF NOT EXISTS current_player INTEGER DEFAULT 1,
  ADD COLUMN IF NOT EXISTS move_count    INTEGER DEFAULT 0,
  ADD COLUMN IF NOT EXISTS expires_at    TIMESTAMPTZ; -- salon expiré après 30 min sans rejoindre

-- ────────────────────────────────────────────────
-- FUNCTION: generate_room_code
-- Code 6 chars alphanumérique unique
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION generate_room_code()
RETURNS TEXT AS $$
DECLARE
  chars TEXT := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  code  TEXT := '';
  i     INTEGER;
BEGIN
  FOR i IN 1..6 LOOP
    code := code || substr(chars, floor(random() * length(chars) + 1)::int, 1);
  END LOOP;
  RETURN code;
END;
$$ LANGUAGE plpgsql;

-- ────────────────────────────────────────────────
-- FUNCTION: create_online_game
-- Crée une partie en attente avec un code unique
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION create_online_game(p_white_id UUID)
RETURNS TABLE(game_id UUID, room_code TEXT) AS $$
DECLARE
  v_code     TEXT;
  v_game_id  UUID;
  v_attempts INTEGER := 0;
BEGIN
  -- Generate unique code (retry up to 10 times)
  LOOP
    v_code := generate_room_code();
    EXIT WHEN NOT EXISTS (SELECT 1 FROM games WHERE games.room_code = v_code AND status != 'finished');
    v_attempts := v_attempts + 1;
    IF v_attempts >= 10 THEN RAISE EXCEPTION 'Could not generate unique room code'; END IF;
  END LOOP;

  INSERT INTO games (
    room_code, player_white_id, status, mode,
    board_state, current_player, expires_at
  ) VALUES (
    v_code, p_white_id, 'waiting', 'online',
    NULL, 1,
    NOW() + INTERVAL '30 minutes'
  )
  RETURNING id INTO v_game_id;

  RETURN QUERY SELECT v_game_id, v_code;
END;
$$ LANGUAGE plpgsql;

-- ────────────────────────────────────────────────
-- FUNCTION: join_online_game
-- Rejoint une partie existante via room_code
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION join_online_game(p_room_code TEXT, p_black_id UUID)
RETURNS TABLE(
  game_id          UUID,
  white_player_id  UUID,
  white_username   TEXT,
  error_message    TEXT
) AS $$
DECLARE
  v_game     RECORD;
BEGIN
  SELECT g.* INTO v_game
  FROM games g
  WHERE g.room_code = UPPER(p_room_code)
    AND g.status = 'waiting'
    AND g.expires_at > NOW();

  IF NOT FOUND THEN
    RETURN QUERY SELECT NULL::UUID, NULL::UUID, NULL::TEXT,
      'Code invalide ou partie expirée'::TEXT;
    RETURN;
  END IF;

  IF v_game.player_white_id = p_black_id THEN
    RETURN QUERY SELECT NULL::UUID, NULL::UUID, NULL::TEXT,
      'Vous ne pouvez pas rejoindre votre propre partie'::TEXT;
    RETURN;
  END IF;

  UPDATE games SET
    player_black_id = p_black_id,
    status = 'in_progress',
    expires_at = NULL
  WHERE id = v_game.id;

  RETURN QUERY
    SELECT v_game.id, v_game.player_white_id,
           (SELECT username FROM players WHERE id = v_game.player_white_id),
           NULL::TEXT;
END;
$$ LANGUAGE plpgsql;

-- ────────────────────────────────────────────────
-- FUNCTION: submit_online_move
-- Enregistre un coup et synchronise l'état du plateau
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION submit_online_move(
  p_game_id       UUID,
  p_player_id     UUID,
  p_from_row      INTEGER,
  p_from_col      INTEGER,
  p_to_row        INTEGER,
  p_to_col        INTEGER,
  p_captures      JSONB,
  p_board_state   JSONB,
  p_next_player   INTEGER,
  p_move_number   INTEGER
)
RETURNS VOID AS $$
BEGIN
  -- Insert the move
  INSERT INTO moves (
    game_id, player_id,
    from_row, from_col, to_row, to_col,
    captures, move_number
  ) VALUES (
    p_game_id, p_player_id,
    p_from_row, p_from_col, p_to_row, p_to_col,
    p_captures, p_move_number
  );

  -- Update game state
  UPDATE games SET
    board_state    = p_board_state,
    current_player = p_next_player,
    move_count     = move_count + 1,
    updated_at     = NOW()
  WHERE id = p_game_id;
END;
$$ LANGUAGE plpgsql;

-- ────────────────────────────────────────────────
-- FUNCTION: finalize_game (mis à jour L4)
-- Finalise la partie + met à jour le leaderboard
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION finalize_game(
  p_game_id     UUID,
  p_winner_id   UUID,
  p_white_id    UUID,
  p_black_id    UUID,
  p_result      TEXT
)
RETURNS VOID AS $$
BEGIN
  UPDATE games SET
    status       = 'finished',
    winner_id    = p_winner_id,
    game_result  = p_result,
    finished_at  = NOW()
  WHERE id = p_game_id;

  -- White player stats
  IF p_white_id IS NOT NULL THEN
    UPDATE players SET
      total_games  = total_games + 1,
      wins    = wins   + CASE WHEN p_result = 'white_wins' THEN 1 ELSE 0 END,
      losses  = losses + CASE WHEN p_result = 'black_wins' THEN 1 ELSE 0 END,
      draws   = draws  + CASE WHEN p_result = 'draw'       THEN 1 ELSE 0 END,
      last_seen_at = NOW()
    WHERE id = p_white_id;
  END IF;

  -- Black player stats
  IF p_black_id IS NOT NULL THEN
    UPDATE players SET
      total_games  = total_games + 1,
      wins    = wins   + CASE WHEN p_result = 'black_wins' THEN 1 ELSE 0 END,
      losses  = losses + CASE WHEN p_result = 'white_wins' THEN 1 ELSE 0 END,
      draws   = draws  + CASE WHEN p_result = 'draw'       THEN 1 ELSE 0 END,
      last_seen_at = NOW()
    WHERE id = p_black_id;
  END IF;
END;
$$ LANGUAGE plpgsql;

-- ────────────────────────────────────────────────
-- CLEANUP: expire les vieilles parties en attente
-- À appeler via un cron job Supabase (pg_cron)
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION cleanup_expired_games()
RETURNS INTEGER AS $$
DECLARE
  v_count INTEGER;
BEGIN
  UPDATE games SET status = 'abandoned'
  WHERE status = 'waiting' AND expires_at < NOW();
  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$ LANGUAGE plpgsql;

-- ────────────────────────────────────────────────
-- REALTIME: activer pour games et moves
-- ────────────────────────────────────────────────
ALTER PUBLICATION supabase_realtime ADD TABLE games;
ALTER PUBLICATION supabase_realtime ADD TABLE moves;
ALTER PUBLICATION supabase_realtime ADD TABLE players;

-- ────────────────────────────────────────────────
-- RLS policies pour online
-- ────────────────────────────────────────────────
-- (Les policies de L2 couvrent déjà games et moves)
-- Rien à ajouter si 001 a déjà été exécuté.
