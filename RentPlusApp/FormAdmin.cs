using System;
using System.Data;
using System.Data.SqlClient;
using System.Windows.Forms;

namespace RentPlusApp
{
    public partial class FormAdmin : Form
    {
        private string connectionString = @"Data Source=DESKTOP-056RCLV;Initial Catalog=RentPlusDB;Integrated Security=True";
        private string currentTable = "RentalContracts";

        private static readonly System.Collections.Generic.Dictionary<string, string> PrimaryKeys =
            new System.Collections.Generic.Dictionary<string, string>
            {
                { "InventoryItems", "item_id" },
                { "Clients", "client_id" },
                { "RentalContracts", "rental_id" },
                { "ServiceRecords", "service_id" }
            };

        public FormAdmin()
        {
            InitializeComponent();
        }

        private void FormAdmin_Load(object sender, EventArgs e)
        {
            LoadData(currentTable);
        }

        private void LoadData(string tableName)
        {
            currentTable = tableName;
            dgvData.DataSource = null;

            try
            {
                string query = $"SELECT * FROM {tableName}";
                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    SqlDataAdapter adapter = new SqlDataAdapter(query, conn);
                    DataTable dt = new DataTable();
                    adapter.Fill(dt);
                    dgvData.DataSource = dt;
                    lblStatus.Text = $"Таблица: {GetTableTitle(tableName)} | Записей: {dt.Rows.Count}";
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка загрузки данных: " + ex.Message, "Ошибка", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private string GetTableTitle(string tableName)
        {
            switch (tableName)
            {
                case "InventoryItems": return "Инвентарь";
                case "Clients": return "Клиенты";
                case "RentalContracts": return "Договоры аренды";
                case "ServiceRecords": return "Сервис";
                default: return tableName;
            }
        }

        private void btnRefresh_Click(object sender, EventArgs e)
        {
            LoadData(currentTable);
        }

        private void btnAdd_Click(object sender, EventArgs e)
        {
            MessageBox.Show(
                "Добавление записей выполняется через SQL Server Management Studio или отдельную форму редактирования.",
                "Добавление", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }

        private void btnEdit_Click(object sender, EventArgs e)
        {
            if (dgvData.CurrentRow == null)
            {
                MessageBox.Show("Выберите запись для редактирования", "Предупреждение", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            string pk = PrimaryKeys[currentTable];
            object id = dgvData.CurrentRow.Cells[pk].Value;
            MessageBox.Show($"Выбрана запись {pk} = {id}. Редактирование выполняется в таблице данных.",
                "Редактирование", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }

        private void btnDelete_Click(object sender, EventArgs e)
        {
            if (dgvData.CurrentRow == null)
            {
                MessageBox.Show("Выберите запись для удаления", "Предупреждение", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            if (!PrimaryKeys.ContainsKey(currentTable))
                return;

            string pk = PrimaryKeys[currentTable];
            object id = dgvData.CurrentRow.Cells[pk].Value;

            DialogResult result = MessageBox.Show(
                $"Удалить запись {pk} = {id}?",
                "Подтверждение", MessageBoxButtons.YesNo, MessageBoxIcon.Question);

            if (result != DialogResult.Yes)
                return;

            try
            {
                string query = $"DELETE FROM {currentTable} WHERE {pk} = @id";
                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    SqlCommand cmd = new SqlCommand(query, conn);
                    cmd.Parameters.AddWithValue("@id", id);
                    cmd.ExecuteNonQuery();
                }

                MessageBox.Show("Запись удалена", "Успех", MessageBoxButtons.OK, MessageBoxIcon.Information);
                LoadData(currentTable);
            }
            catch (Exception ex)
            {
                MessageBox.Show("Не удалось удалить запись: " + ex.Message, "Ошибка", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void btnSearch_Click(object sender, EventArgs e)
        {
            if (!(dgvData.DataSource is DataTable dt) || dgvData.Columns.Count == 0)
                return;

            string searchValue = Microsoft.VisualBasic.Interaction.InputBox("Введите значение для поиска:", "Поиск", "");
            if (string.IsNullOrEmpty(searchValue))
            {
                dt.DefaultView.RowFilter = string.Empty;
                lblStatus.Text = $"Таблица: {GetTableTitle(currentTable)} | Записей: {dt.Rows.Count}";
                return;
            }

            string columnName = dgvData.Columns[0].DataPropertyName;
            if (string.IsNullOrEmpty(columnName))
                columnName = dgvData.Columns[0].Name;

            dt.DefaultView.RowFilter = $"CONVERT([{columnName}], 'System.String') LIKE '%{searchValue.Replace("'", "''")}%'";
            lblStatus.Text = $"Найдено: {dt.DefaultView.Count} из {dt.Rows.Count}";
        }

        private void exitToolStripMenuItem_Click(object sender, EventArgs e)
        {
            FormNavigation.ReturnToLogin(this);
        }

        private void инвентарьToolStripMenuItem_Click(object sender, EventArgs e)
        {
            LoadData("InventoryItems");
        }

        private void клиентыToolStripMenuItem_Click(object sender, EventArgs e)
        {
            LoadData("Clients");
        }

        private void договорыАрендыToolStripMenuItem_Click(object sender, EventArgs e)
        {
            LoadData("RentalContracts");
        }

        private void сервисToolStripMenuItem_Click(object sender, EventArgs e)
        {
            LoadData("ServiceRecords");
        }

        private void отчётыToolStripMenuItem_Click(object sender, EventArgs e)
        {
            try
            {
                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    int items = ExecuteScalarInt(conn, "SELECT COUNT(*) FROM InventoryItems");
                    int clients = ExecuteScalarInt(conn, "SELECT COUNT(*) FROM Clients");
                    int contracts = ExecuteScalarInt(conn, "SELECT COUNT(*) FROM RentalContracts WHERE status = 'active'");
                    int service = ExecuteScalarInt(conn, "SELECT COUNT(*) FROM ServiceRecords WHERE service_completed = 0");

                    MessageBox.Show(
                        $"Отчёт по системе:\n\n" +
                        $"Единиц инвентаря: {items}\n" +
                        $"Клиентов: {clients}\n" +
                        $"Активных договоров: {contracts}\n" +
                        $"Незавершённых сервисных работ: {service}",
                        "Отчёты", MessageBoxButtons.OK, MessageBoxIcon.Information);
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка формирования отчёта: " + ex.Message, "Ошибка", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private static int ExecuteScalarInt(SqlConnection conn, string query)
        {
            return Convert.ToInt32(new SqlCommand(query, conn).ExecuteScalar());
        }
    }
}
