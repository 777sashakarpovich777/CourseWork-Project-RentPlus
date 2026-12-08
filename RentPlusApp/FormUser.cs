using System;
using System.Data;
using System.Data.SqlClient;
using System.Windows.Forms;

namespace RentPlusApp
{
    public partial class FormUser : Form
    {
        private string connectionString = @"Data Source=DESKTOP-056RCLV;Initial Catalog=RentPlusDB;Integrated Security=True";
        private int clientId;
        private bool showingRentals;

        public FormUser(int clientId)
        {
            InitializeComponent();
            this.clientId = clientId;
            dtpStartDate.Value = DateTime.Today;
            dtpEndDate.Value = DateTime.Today.AddDays(1);
            LoadCategories();
        }

        private void FormUser_Load(object sender, EventArgs e)
        {
            showingRentals = false;
            LoadAvailableInventory();
        }

        private void LoadCategories()
        {
            try
            {
                string query = "SELECT category_id, category_name FROM Categories ORDER BY category_name";
                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    SqlDataAdapter adapter = new SqlDataAdapter(query, conn);
                    DataTable dt = new DataTable();
                    adapter.Fill(dt);

                    DataRow allRow = dt.NewRow();
                    allRow["category_id"] = 0;
                    allRow["category_name"] = "Все категории";
                    dt.Rows.InsertAt(allRow, 0);

                    cmbCategory.DisplayMember = "category_name";
                    cmbCategory.ValueMember = "category_id";
                    cmbCategory.DataSource = dt;
                    cmbCategory.SelectedIndex = 0;
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка загрузки категорий: " + ex.Message, "Ошибка", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void LoadAvailableInventory()
        {
            showingRentals = false;
            panelFilter.Visible = true;
            btnBook.Visible = true;

            string query = @"
                SELECT ii.item_id, ic.model_name, c.category_name, ip.status_name, ic.base_price
                FROM InventoryItems ii
                JOIN InventoryCatalog ic ON ii.catalog_id = ic.catalog_id
                JOIN Categories c ON ic.category_id = c.category_id
                JOIN InventoryStatuses ip ON ii.current_status_id = ip.status_id
                WHERE ip.status_name = 'available'";

            if (cmbCategory.SelectedValue != null && Convert.ToInt32(cmbCategory.SelectedValue) > 0)
            {
                query += " AND c.category_id = @category_id";
            }

            try
            {
                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    SqlCommand cmd = new SqlCommand(query, conn);
                    if (cmbCategory.SelectedValue != null && Convert.ToInt32(cmbCategory.SelectedValue) > 0)
                    {
                        cmd.Parameters.AddWithValue("@category_id", cmbCategory.SelectedValue);
                    }

                    SqlDataAdapter adapter = new SqlDataAdapter(cmd);
                    DataTable dt = new DataTable();
                    adapter.Fill(dt);
                    dgvInventory.DataSource = dt;
                    lblStatus.Text = $"Каталог | Доступно единиц: {dt.Rows.Count} | Период: {dtpStartDate.Value:dd.MM.yyyy} — {dtpEndDate.Value:dd.MM.yyyy}";
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка загрузки каталога: " + ex.Message, "Ошибка", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void LoadMyRentals()
        {
            showingRentals = true;
            panelFilter.Visible = false;
            btnBook.Visible = false;


            string query = @"
                SELECT rc.contract_number, rc.start_date, rc.planned_end_date, rc.actual_end_date, rc.status,
                       rc.total_rental_cost
                FROM RentalContracts rc
                WHERE rc.client_id = @client_id
                ORDER BY rc.start_date DESC";

            try
            {
                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    SqlCommand cmd = new SqlCommand(query, conn);
                    cmd.Parameters.AddWithValue("@client_id", clientId);
                    SqlDataAdapter adapter = new SqlDataAdapter(cmd);
                    DataTable dt = new DataTable();
                    adapter.Fill(dt);
                    dgvInventory.DataSource = dt;
                    lblStatus.Text = $"Мои аренды | Договоров: {dt.Rows.Count}";
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка загрузки аренд: " + ex.Message, "Ошибка", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void btnFilter_Click(object sender, EventArgs e)
        {
            if (dtpEndDate.Value.Date < dtpStartDate.Value.Date)
            {
                MessageBox.Show("Дата окончания не может быть раньше даты начала.", "Проверка дат",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            if (!showingRentals)
                LoadAvailableInventory();
        }

        private void btnRefresh_Click(object sender, EventArgs e)
        {
            if (showingRentals)
                LoadMyRentals();
            else
                LoadAvailableInventory();
        }

        private void btnBook_Click(object sender, EventArgs e)
        {
            if (dgvInventory.CurrentRow == null)
            {
                MessageBox.Show("Выберите единицу инвентаря для бронирования", "Предупреждение",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            if (dtpEndDate.Value.Date < dtpStartDate.Value.Date)
            {
                MessageBox.Show("Укажите корректный период аренды.", "Проверка дат",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            int itemId = Convert.ToInt32(dgvInventory.CurrentRow.Cells["item_id"].Value);
            string modelName = dgvInventory.CurrentRow.Cells["model_name"].Value.ToString();

            DialogResult result = MessageBox.Show(
                $"Забронировать «{modelName}» на период {dtpStartDate.Value:dd.MM.yyyy} — {dtpEndDate.Value:dd.MM.yyyy}?",
                "Подтверждение бронирования", MessageBoxButtons.YesNo, MessageBoxIcon.Question);

            if (result == DialogResult.Yes)
            {
                MessageBox.Show(
                    "Заявка на бронирование отправлена. Ожидайте подтверждения оператора.",
                    "Успех", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
        }

        private void каталогИнвентаряToolStripMenuItem_Click(object sender, EventArgs e)
        {
            LoadAvailableInventory();
        }

        private void моиАрендыToolStripMenuItem_Click(object sender, EventArgs e)
        {
            LoadMyRentals();
        }

        private void профильToolStripMenuItem_Click(object sender, EventArgs e)
        {
            try
            {
                string query = @"
                    SELECT last_name, first_name, patronymic, passport_series, passport_number, phone, email, registration_date
                    FROM Clients WHERE client_id = @client_id";

                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    SqlCommand cmd = new SqlCommand(query, conn);
                    cmd.Parameters.AddWithValue("@client_id", clientId);

                    using (SqlDataReader reader = cmd.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            string patronymic = reader["patronymic"] == DBNull.Value ? "" : reader["patronymic"].ToString();
                            string email = reader["email"] == DBNull.Value ? "—" : reader["email"].ToString();

                            MessageBox.Show(
                                $"ФИО: {reader["last_name"]} {reader["first_name"]} {patronymic}\n" +
                                $"Паспорт: {reader["passport_series"]} {reader["passport_number"]}\n" +
                                $"Телефон: {reader["phone"]}\n" +
                                $"Email: {email}\n" +
                                $"Дата регистрации: {Convert.ToDateTime(reader["registration_date"]):dd.MM.yyyy}",
                                "Профиль", MessageBoxButtons.OK, MessageBoxIcon.Information);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка загрузки профиля: " + ex.Message, "Ошибка", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void выходToolStripMenuItem_Click(object sender, EventArgs e)
        {
            FormNavigation.ReturnToLogin(this);
        }
    }
}
