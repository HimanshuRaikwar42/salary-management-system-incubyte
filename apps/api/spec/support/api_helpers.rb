module ApiHelpers
  def login(user)
    post "/api/v1/login", params: { email: user.email, password: "Password123!" }, as: :json
    { "Authorization" => "Bearer #{response.parsed_body.fetch("token")}" }
  end
end
