ALTER TABLE public.ground_bookings ALTER COLUMN platform_fee_per_player SET DEFAULT 0;

CREATE OR REPLACE FUNCTION public.booking_compute() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  IF NEW.booking_date < (now() AT TIME ZONE 'Asia/Kolkata')::date THEN
    RAISE EXCEPTION 'Date cannot be in the past';
  END IF;
  NEW.platform_fee_per_player := 0;
  NEW.status := 'confirmed';
  NEW.host_id := auth.uid();
  NEW.amount_per_player := ceil(NEW.total_price / NEW.required_players)::int;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.matches_from_booking() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE b ground_bookings;
BEGIN
  IF NEW.booking_id IS NULL THEN
    NEW.ground_price := NULL;
    NEW.amount_per_player := NULL;
    RETURN NEW;
  END IF;
  SELECT * INTO b FROM ground_bookings WHERE id = NEW.booking_id;
  IF b.id IS NULL OR b.host_id <> NEW.host_id OR b.status <> 'confirmed' THEN
    RAISE EXCEPTION 'Invalid booking';
  END IF;
  NEW.ground_id := b.ground_id;
  NEW.max_players := b.required_players;
  NEW.ground_price := b.total_price::int;
  NEW.amount_per_player := ceil(b.total_price / b.required_players)::int;
  NEW.fee := NEW.amount_per_player;
  RETURN NEW;
END $$;