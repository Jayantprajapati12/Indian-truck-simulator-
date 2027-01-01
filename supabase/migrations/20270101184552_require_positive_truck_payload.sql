-- Truck catalogue payload must be positive; a zero-payload truck cannot be used for freight.
-- Existing catalogue rows were checked before this constraint was applied.
ALTER TABLE public.truck_catalog
  ADD CONSTRAINT truck_catalog_payload_must_be_positive CHECK (payload_kg > 0);
