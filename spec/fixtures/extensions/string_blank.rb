class String
  def blank?
    match?(/\A\s*\z/)
  end
end
