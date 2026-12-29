module Mm::CompaniesHelper

  def list_of_month_of_pay_day_definition
    [['当月', 0], ['翌月', 1], ['翌々月', 2]]
  end

  def list_of_social_insurance_collection
    [['当月徴収', true], ['翌月徴収', false]]
  end

end
