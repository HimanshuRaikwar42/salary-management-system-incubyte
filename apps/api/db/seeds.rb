require_relative "seed_profiles"

profile = ENV.fetch("SEED_PROFILE", SeedProfiles::DEFAULT_PROFILE)
SeedProfiles.call(profile: profile)
