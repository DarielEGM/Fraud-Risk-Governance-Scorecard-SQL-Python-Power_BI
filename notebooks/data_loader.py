import pandas as pd
import psycopg2

def load_data(db_name: str = "Payment_Card_Fraud_2025",
              db_user: str = "postgres",
              db_pass: str = "0515",
              db_host: str = "localhost",
              db_port: str = "5432") -> pd.DataFrame:
    """
    Loads ALL clean transaction data from the PostgreSQL 'transactions' table 
    into a Pandas DataFrame for Exploratory Data Analysis (EDA).
    
    This function ensures robustness by handling connection errors and returning 
    an empty DataFrame on failure.
    """
    
    # 1. Initialization and SQL Query Definition
    df_clean = pd.DataFrame() 
    conn = None
    
    query = """
        SELECT *
        FROM transactions;
    """

    # 2. Connection and Data Loading (Robust Try-Except Block)
    try:
        # CONEXIÓN
        conn = psycopg2.connect(dbname=db_name, user=db_user, password=db_pass, host=db_host, port=db_port)
        print("Successful connection to the database. ✅")
        
        # Uso de pd.read_sql_query para ejecutar SQL y obtener el DataFrame
        df_clean = pd.read_sql_query(query, conn)
        
        # RESULTADO EXITOSO
        print("Data successfully loaded into a Pandas DataFrame. 📊")
        print(f"Number of rows loaded: {df_clean.shape[0]}")
        
    except psycopg2.OperationalError as e:
        # Captura errores específicos de credenciales/conexión de PostgreSQL (ej: contraseña incorrecta)
        print(f"❌ DATABASE CONNECTION ERROR (psycopg2): Check credentials, DB name, or server status. Error: {e}")
    except Exception as e:
        # Captura cualquier otro error (ej: tabla no existe, error de pandas)
        print(f"❌ GENERIC ERROR: An unexpected error occurred during data loading. Error: {e}")
        
    finally:
        # Asegura que la conexión se cierre
        if conn:
            conn.close()
            print("Database connection closed. 🔒")
            
    # 3. Return the DataFrame (empty if failed, full if succeeded)
    return df_clean