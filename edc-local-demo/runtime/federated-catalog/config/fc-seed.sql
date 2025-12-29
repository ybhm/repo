-- Target node directory seed for local demo
-- NOTE: For H2, we store supported_protocols as VARCHAR containing JSON.
-- The SqlTargetNodeDirectory expects a JSON string that Jackson can parse into List<String>.

CREATE TABLE IF NOT EXISTS edc_target_node_directory (
  id VARCHAR PRIMARY KEY NOT NULL,
  name VARCHAR NOT NULL,
  target_url VARCHAR NOT NULL,
  supported_protocols VARCHAR
);

-- Target URL includes the version path (/2025-1) because the protocol used is dataspace-protocol-http:2025-1
MERGE INTO edc_target_node_directory (id, name, target_url, supported_protocols) KEY(id)
VALUES (
  'provider',
  'provider',
  'http://localhost:9193/protocol/2025-1',
  '["dataspace-protocol-http:2025-1"]'
);


