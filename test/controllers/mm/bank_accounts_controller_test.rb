require 'test_helper'

class Mm::BankAccountsControllerTest < ActionController::TestCase

  def test_一覧
    sign_in admin
    get :index
    assert_response :success
    assert_template :index
  end

  def test_追加
    sign_in admin
    get :new, :xhr => true
    assert_response :success
    assert_template :new
  end
  
  def test_登録
    sign_in admin
    post :create, :xhr => true, :params => {:bank_account => valid_bank_account_params}
    assert_response :success
    assert_template 'common/reload'
  end

  def test_登録_入力エラー
    sign_in admin
    post :create, :xhr => true, :params => {:bank_account => invalid_bank_account_params}
    assert_response :success
    assert_template :new
  end
  
  def test_編集
    sign_in admin
    get :edit, :xhr => true, :params => {:id => bank_account.id}
    assert_response :success
    assert_template :edit
  end
  
  def test_更新
    sign_in admin
    patch :update, :xhr => true, :params => {:id => bank_account.id, :bank_account => valid_bank_account_params}
    assert_response :success
    assert_template 'common/reload'
  end

  def test_更新_入力エラー
    sign_in admin
    patch :update, :xhr => true, :params => {:id => bank_account.id, :bank_account => invalid_bank_account_params}
    assert_response :success
    assert_template :edit
  end

  def test_削除
    sign_in admin
    delete :destroy, :params => {:id => bank_account.id}
    assert_response :redirect
    assert_redirected_to :action => 'index'
  end

  def test_無効化
    sign_in admin
    post :disable, params: {id: bank_account.id}
    assert_response :redirect
    assert_redirected_to action: 'index'
    assert bank_account.reload.disabled?
  end

  def test_参照ありでは無効化できない
    sign_in admin
    account = BankAccount.find(3)
    assert Investment.where(bank_account_id: account.id).exists?

    post :disable, params: {id: account.id}
    assert_redirected_to action: 'index'
    assert_not account.reload.disabled?
    assert flash[:is_error_message]
    assert_equal [ERR_BANK_ACCOUNT_DISABLE_LINKED], flash[:notice]
  end

  def test_状態で検索できる
    sign_in admin
    enabled = bank_account
    disabled = BankAccount.find(2)
    disabled.update_columns(disabled: true)

    get :index, params: {finder: {disabled: 'false'}, commit: '表示'}
    assert_response :success
    assert_includes assigns(:bank_accounts), enabled
    assert_not_includes assigns(:bank_accounts), disabled

    get :index, params: {finder: {disabled: 'true'}, commit: '表示'}
    assert_response :success
    assert_includes assigns(:bank_accounts), disabled
    assert_not_includes assigns(:bank_accounts), enabled
  end

  def test_金融機関が未登録
    Bank.delete_all
    sign_in admin
    get :index
    assert_response :success
    assert_template :check_banks
    assert_select '.alert-info', text: /金融口座を追加するには金融機関の登録が必要です/
    assert_select '.alert-info a[href=?]', mm_banks_path, text: '金融機関管理へ'
  end
end
