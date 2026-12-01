# The JSON of `gh pr view` for a PR whose CI jobs ended as given.
module PrFalso
  JOBS = %w[test e2e].freeze

  def pr_json(numero = 7, checks: { "test" => "SUCCESS", "e2e" => "SUCCESS" }, **campos)
    rollup = checks.map do |nome, fim|
      { "name" => nome, "status" => fim ? "COMPLETED" : "IN_PROGRESS", "conclusion" => fim.to_s,
        "detailsUrl" => "https://github.com/o/r/actions/runs/100/job/#{nome.sum}" }
    end
    { "number" => numero, "title" => "feat: #{numero}", "state" => "OPEN", "isDraft" => false,
      "baseRefName" => "main", "headRefName" => "add/pr-#{numero}", "headRefOid" => "abc#{numero}",
      "isCrossRepository" => false, "mergeable" => "MERGEABLE", "statusCheckRollup" => rollup }
      .merge(campos.transform_keys(&:to_s)).to_json
  end
end
