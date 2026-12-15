package test

import (
	"context"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	ycvpc "github.com/yandex-cloud/go-genproto/yandex/cloud/vpc/v1"
	ycsdk "github.com/yandex-cloud/go-sdk"
	"github.com/yandex-cloud/go-sdk/iamkey"
)

func TestVmProdSgCheck(t *testing.T) {
	opts := terraformOptions()

	sgID := terraform.Output(t, opts, "prod_security_group_id")
	sgName := terraform.Output(t, opts, "prod_security_group_name")
	require.NotEmpty(t, sgID, "prod_security_group_id output must not be empty")
	require.NotEmpty(t, sgName, "prod_security_group_name output must not be empty")

	keyPath := os.Getenv("YC_SERVICE_ACCOUNT_KEY_FILE")
	if keyPath == "" {
		keyPath = filepath.Join("..", "authorized_key.json")
	}

	key, err := iamkey.ReadFromJSONFile(keyPath)
	require.NoError(t, err, "read Yandex Cloud service account key %q", keyPath)

	credentials, err := ycsdk.ServiceAccountKey(key)
	require.NoError(t, err, "build Yandex Cloud credentials from %q", keyPath)

	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	sdk, err := ycsdk.Build(ctx, ycsdk.Config{Credentials: credentials})
	require.NoError(t, err, "initialize Yandex Cloud SDK")
	defer func() {
		_ = sdk.Shutdown(context.Background())
	}()

	actualSG, err := sdk.VPC().SecurityGroup().Get(ctx, &ycvpc.GetSecurityGroupRequest{
		SecurityGroupId: sgID,
	})
	require.NoError(t, err, "security group %q from Terraform output must exist", sgID)

	assert.Equal(t, sgID, actualSG.Id)
	assert.Equal(t, sgName, actualSG.Name)
}
