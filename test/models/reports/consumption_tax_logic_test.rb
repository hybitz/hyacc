require 'test_helper'

class Reports::ConsumptionTaxLogicTest < ActiveSupport::TestCase

  FISCAL_YEAR = 2025

  def setup
    JournalDetail.delete_all
    Journal.delete_all
  end

  def test_第一表_税額の計算
    create_entry(ACCOUNT_CODE_SALE, DC_TYPE_CREDIT, 10_000_500)
    create_entry(expense_code, DC_TYPE_DEBIT, 1_000_000, tax_rate: 0.1)
    create_entry(expense_code, DC_TYPE_CREDIT, 100_000, tax_rate: 0.1)
    create_entry(expense_code, DC_TYPE_DEBIT, 200_000, tax_rate: 0.08)

    model = build_model(Reports::ConsumptionTax::Form1Logic)

    assert_equal 10_000_500, model.total_sale_amount
    # 課税標準額は千円未満切り捨て
    assert_equal 10_000_000, model.total_standard_sale_amount
    assert_equal 780_000, model.total_sale_tax_amount
    # 貸方は仕入の戻しとして差し引く
    assert_equal 900_000, model.taxable_purchase_amount
    assert_equal 200_000, model.reduced_taxable_purchase_amount
    assert_equal 70_200 + 12_480, model.total_taxable_purchase_tax_amount
    # 税額は百円未満切り捨て
    assert_equal 697_300, model.total_tax_amount
    assert_equal 196_600, model.total_local_tax_amount
    assert_equal 697_300, model.tax_payment_amount
    assert_equal 196_600, model.local_tax_payment_amount
    assert_equal 893_900, model.total_tax_payment_amount
  end

  def test_第一表_会計年度外の仕訳は含めない
    create_entry(ACCOUNT_CODE_SALE, DC_TYPE_CREDIT, 3_000_000, fiscal_year: FISCAL_YEAR - 1)
    create_entry(expense_code, DC_TYPE_DEBIT, 500_000, tax_rate: 0.1, fiscal_year: FISCAL_YEAR - 1)

    model = build_model(Reports::ConsumptionTax::Form1Logic)

    assert_equal 0, model.total_sale_amount
    assert_equal 0, model.taxable_purchase_amount
  end

  def test_第一表_基準期間の課税売上高は2期前の売上
    create_entry(ACCOUNT_CODE_SALE, DC_TYPE_CREDIT, 5_000_000, fiscal_year: FISCAL_YEAR - 2)
    create_entry(ACCOUNT_CODE_SALE, DC_TYPE_CREDIT, 7_000_000, fiscal_year: FISCAL_YEAR - 1)

    model = build_model(Reports::ConsumptionTax::Form1Logic)

    assert_equal 5_000_000, model.standard_sale_amount_of_base_period
  end

  def test_第二表と付表の集計
    create_entry(ACCOUNT_CODE_SALE, DC_TYPE_CREDIT, 2_000_000)
    create_entry(expense_code, DC_TYPE_DEBIT, 300_000, tax_rate: 0.1)
    create_entry(expense_code, DC_TYPE_DEBIT, 100_000, tax_rate: 0.08)

    [
      Reports::ConsumptionTax::Form2Logic,
      Reports::ConsumptionTax::Appendix1B3Logic,
      Reports::ConsumptionTax::Appendix2B3Logic
    ].each do |logic|
      model = build_model(logic)

      assert_equal 2_000_000, model.total_sale_amount, logic.name
      assert_equal 300_000, model.taxable_purchase_amount, logic.name
      assert_equal 100_000, model.reduced_taxable_purchase_amount, logic.name
      assert_equal 23_400 + 6_240, model.total_taxable_purchase_tax_amount, logic.name
    end
  end

  def test_付表2_3_税込金額
    create_entry(expense_code, DC_TYPE_DEBIT, 300_000, tax_rate: 0.1)
    create_entry(expense_code, DC_TYPE_DEBIT, 100_000, tax_rate: 0.08)

    model = build_model(Reports::ConsumptionTax::Appendix2B3Logic)

    assert_equal 400_000, model.total_taxable_purchase_amount
    assert_equal 330_000, model.taxable_purchase_amount_with_tax
    assert_equal 108_000, model.reduced_taxable_purchase_amount_with_tax
    assert_equal 438_000, model.total_taxable_purchase_amount_with_tax
  end

  private

  def company
    user.employee.company
  end

  def expense_code
    expense_account.code
  end

  def build_model(logic)
    finder = TaxReportFinder.new(fiscal_year: FISCAL_YEAR)
    finder.company_id = company.id
    logic.new(finder).build_model
  end

  # 集計対象の明細と、相手科目（現金）の明細からなる伝票を登録する
  def create_entry(account_code, dc_type, amount, tax_rate: 0, fiscal_year: FISCAL_YEAR)
    journal = Journal.new(
      company: company,
      ym: HyaccDateUtil.get_start_year_month_of_fiscal_year(fiscal_year, company.start_month_of_fiscal_year),
      day: 1,
      remarks: 'テスト',
      slip_type: SLIP_TYPE_TRANSFER,
      create_user_id: user.id,
      update_user_id: user.id)
    journal.journal_details.build(
      detail_no: 1,
      dc_type: dc_type,
      account: Account.find_by_code(account_code),
      branch: user.employee.default_branch,
      amount: amount,
      tax_rate: tax_rate)
    journal.journal_details.build(
      detail_no: 2,
      dc_type: dc_type == DC_TYPE_DEBIT ? DC_TYPE_CREDIT : DC_TYPE_DEBIT,
      account: Account.find_by_code(ACCOUNT_CODE_CASH),
      branch: user.employee.default_branch,
      amount: amount,
      tax_rate: 0)
    journal.save!(validate: false)
  end

end
