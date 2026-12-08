-- Migrate user account flags.
-- Existing non-NULL home paths become home=true; NULL becomes home=false.
-- The shell is selected by the provisioning scripts for the target OS.

ALTER TABLE csng.users
    ALTER COLUMN home TYPE boolean USING (home IS NOT NULL),
    ALTER COLUMN home SET DEFAULT false,
    ALTER COLUMN home SET NOT NULL,
    ADD COLUMN IF NOT EXISTS admin boolean NOT NULL DEFAULT false,
    DROP COLUMN IF EXISTS shell;
