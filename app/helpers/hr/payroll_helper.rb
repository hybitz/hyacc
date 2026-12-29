module Hr::PayrollHelper

  # 健康保険料と所得税の取得
  def get_tax(ym, employee_id, monthly_standard, salary, commuting_allowance, housing_allowance, qualification_allowance, pay_day: nil, is_bonus: false)
    payroll = Payroll.new
    
    e = Employee.find(employee_id)
    raise "翌月払い以外は対応していません。" if e.company.month_of_pay_day_definition != 1   
    pay_day ||= e.company.get_actual_pay_day_for(ym)

    payroll.ym = ym
    payroll.employee = e
    payroll.is_bonus = is_bonus
    payroll.pay_day = pay_day
    if payroll.is_bonus?
      payroll.temporary_salary = salary.to_i
    else
      payroll.base_salary = salary.to_i
      payroll.commuting_allowance = commuting_allowance.to_i
      payroll.housing_allowance = housing_allowance.to_i
      payroll.qualification_allowance = qualification_allowance.to_i

      payroll.monthly_standard = monthly_standard.to_i
    end

    # 社会保険
    payroll.calc_social_insurance

    # 雇用保険
    payroll.calc_employment_insurance

    # 源泉徴収税
    payroll.calc_income_tax

    payroll
  end

  def get_pay_day(ym, employee_id)
    company = Employee.find(employee_id).company
    company.get_actual_pay_day_for(ym)
  end

end
