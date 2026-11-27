namespace :seed do
  namespace :profile do
    desc "Seed 1,000 employees (small profile)"
    task small: :environment do
      ENV["SEED_PROFILE"] = "small"
      Rails.application.load_seed
    end

    desc "Seed 5,000 employees (medium profile)"
    task medium: :environment do
      ENV["SEED_PROFILE"] = "medium"
      Rails.application.load_seed
    end

    desc "Seed 10,000 employees (large profile)"
    task large: :environment do
      ENV["SEED_PROFILE"] = "large"
      Rails.application.load_seed
    end
  end
end
