import csv
import datetime

file_dir = r"sol_flares_csv/"
COL_NAME_IRRADIANCE = "Irradiance"  # Column name for irradiance in the CSV file
COL_NAME_TIMESTAMP_UTC = "timestamp_utc"  # Column name for timestamp in the CSV file
COL_NAME_TIMESTAMP_S = "time [s]"  # Column name for timestamp in seconds in the CSV file

def load_data_from_csv(file_path):
    first_time = None
    time = []
    irradiance_data = []
    with open(file_dir+file_path, 'r') as csvfile:
        sample = csvfile.read(4096)
        csvfile.seek(0)

        dialect = csv.Sniffer().sniff(sample)
        #print("Delimiter:", repr(dialect.delimiter))

        reader = csv.DictReader(csvfile, dialect=dialect)
        colNames = reader.fieldnames

        for row in reader:
            if COL_NAME_TIMESTAMP_UTC in colNames:
                raw = row[COL_NAME_TIMESTAMP_UTC]
                t = datetime.datetime.fromisoformat(raw.replace('Z', '+00:00')).timestamp()
                if first_time is None:
                    first_time = t
                time.append(t-first_time)
            elif COL_NAME_TIMESTAMP_S in colNames:
                time.append(float(row[COL_NAME_TIMESTAMP_S].replace(',', '.') ))
            irradiance_data.append(float(row[COL_NAME_IRRADIANCE].replace(',', '.') ))
    return time, irradiance_data

if __name__ == "__main__":
    file_path = f"sol1.csv"
    time, irradiance_data = load_data_from_csv(file_path)
    print(f"Loaded {len(time)} samples from {file_path}")
    print(f"First 5 timestamps: {time[:5]}")
    print(f"First 5 irradiance values: {irradiance_data[:5]}")