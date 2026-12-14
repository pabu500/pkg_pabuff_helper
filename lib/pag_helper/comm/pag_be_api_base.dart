import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:flutter/foundation.dart';

enum PagSvcType { usersvc2, ppmsvc, oresvc2 }

enum ApiCode {
  requestMissingParameter('REQUEST_MISSING_PARAMETER'),
  resultGenericError('RESULT_GENERIC_ERROR'),
  resultNotFound('RESULT_NOT_FOUND'),
  resultTimeOut('RESULT_TIMEOUT'),
  resultDatabaseError('RESULT_DATABASE_ERROR'),
  unknownError('UNKNOWN_ERROR'),
  ;

  const ApiCode(this.code);

  final String code;
}

class PagUrlController {
  late PagPortalProjectScope _activePortalProjectScope;
  PagPortalProjectScope get activePortalProjectScope =>
      _activePortalProjectScope;

  late String _usersvcURL;
  String get usersvcURL => _usersvcURL;

  // late String _ppmsvcURL;
  // String get ppmsvcURL => _ppmsvcURL;

  late String _oresvcURL;
  String get oresvcURL => _oresvcURL;

  late String _destPortalURL;
  String get destPortalURL => _destPortalURL;

  PagUrlController(MdlPagUser? loggedInUser, MdlPagAppConfig pagAppConfig) {
    _usersvcURL = getProjectHostUser(loggedInUser, pagAppConfig);
    // _ppmsvcURL = getProjectHostPpmsvc(loggedInUser, pagAppConfig);
    _oresvcURL = getProjectHostOre(loggedInUser, pagAppConfig);
    _destPortalURL = getProjectHostDestPortal(loggedInUser);
  }

  String getUrl(PagSvcType svcType, String endpoint) {
    switch (svcType) {
      case PagSvcType.usersvc2:
        return '$_usersvcURL$endpoint';
      // case PagSvcType.ppmsvc:
      //   return '$_ppmsvcURL$endpoint';
      case PagSvcType.oresvc2:
        return '$_oresvcURL$endpoint';
      default:
        throw Exception('Service type not recognized');
    }
  }

  String getProjectHostUser(
      MdlPagUser? loggedInUser, MdlPagAppConfig pagAppConfig) {
    PagPortalProjectScope activeProjectScope = PagPortalProjectScope.none;
    if (loggedInUser != null) {
      if (loggedInUser.selectedScope.projectProfile != null) {
        activeProjectScope =
            loggedInUser.selectedScope.projectProfile!.portalProjectScope;
      }
    }
    // bool useDevUsersvc = pagAppConfig.useDevUsersvc;
    // switch (activeProjectScope) {
    //   case PagPortalProjectScope.GI_DE:
    //     return kDebugMode
    //         ? PagUrlBase.dUsersvcUrl
    //         : useDevUsersvc
    //             ? PagUrlBase.rDevUsersvcUrl
    //             : PagUrlBase.rProdUsersvcUrl;
    //   case PagPortalProjectScope.PA_EMS:
    //     return kDebugMode
    //         ? PagUrlBase.dUsersvcUrl
    //         : useDevUsersvc
    //             ? PagUrlBase.rDevUsersvcUrl
    //             : PagUrlBase.rProdUsersvcUrl;
    //   default:
    //     return kDebugMode
    //         ? PagUrlBase.dUsersvcUrl
    //         : useDevUsersvc
    //             ? PagUrlBase.rDevUsersvcUrl
    //             : PagUrlBase.rProdUsersvcUrl;
    // }

    String userEnv = pagAppConfig.userSvcEnv;
    switch (userEnv) {
      case 'prod':
        return kDebugMode ? PagUrlBase.dUsersvcUrl : PagUrlBase.rProdUsersvcUrl;
      case 'test':
        return kDebugMode ? PagUrlBase.dUsersvcUrl : PagUrlBase.rTestUsersvcUrl;
      case 'dev':
        return kDebugMode ? PagUrlBase.dUsersvcUrl : PagUrlBase.rDevUsersvcUrl;
      default:
        return kDebugMode ? PagUrlBase.dUsersvcUrl : PagUrlBase.rDevUsersvcUrl;
    }
  }

  // String getProjectHostPpmsvc(
  //     MdlPagUser? loggedInUser, MdlPagAppConfig pagAppConfig) {
  //   PagPortalProjectScope activeProjectScope = PagPortalProjectScope.none;
  //   if (loggedInUser != null) {
  //     if (loggedInUser.selectedScope.projectProfile != null) {
  //       activeProjectScope =
  //           loggedInUser.selectedScope.projectProfile!.portalProjectScope;
  //     }
  //   }

  //   String ppmsvcEnv = pagAppConfig.ppmsvcEnv;
  //   switch (ppmsvcEnv) {
  //     case 'prod':
  //       return kDebugMode ? PagUrlBase.dPpmsvcUrl : PagUrlBase.rProdPpmsvcUrl;
  //     case 'test':
  //       return kDebugMode ? PagUrlBase.dPpmsvcUrl : PagUrlBase.rTestPpmsvcUrl;
  //     case 'dev':
  //       return kDebugMode ? PagUrlBase.dPpmsvcUrl : PagUrlBase.rDevPpmsvcUrl;
  //     default:
  //       return kDebugMode ? PagUrlBase.dPpmsvcUrl : PagUrlBase.rDevPpmsvcUrl;
  //   }
  // }

  String getProjectHostOre(
      MdlPagUser? loggedInUser, MdlPagAppConfig pagAppConfig) {
    PagPortalProjectScope activeProjectScope = PagPortalProjectScope.none;

    if (loggedInUser != null) {
      if (loggedInUser.selectedScope.projectProfile != null) {
        activeProjectScope =
            loggedInUser.selectedScope.projectProfile!.portalProjectScope;
      }
    }

    // bool useDevOresvc = pagAppConfig.useDevOresvc;
    String oreEnv = pagAppConfig.oreSvcEnv;
    // switch (activeProjectScope) {
    //   case PagPortalProjectScope.GI_DE:
    //     return kDebugMode
    //         ? PagUrlBase.dOresvcUrl
    //         : oreEnv == 'prod'
    //             ? PagUrlBase.rProdOresvcUrl
    //             : PagUrlBase.rProdOresvcUrl;
    //   case PagPortalProjectScope.PA_EMS:
    //     return kDebugMode
    //         ? PagUrlBase.dOresvcUrl
    //         : useDevOresvc
    //             ? PagUrlBase.rDevOresvcUrl
    //             : PagUrlBase.rProdOresvcUrl;
    //   default:
    //     return kDebugMode
    //         ? PagUrlBase.dOresvcUrl
    //         : useDevOresvc
    //             ? PagUrlBase.rDevOresvcUrl
    //             : PagUrlBase.rProdOresvcUrl;
    // }

    switch (oreEnv) {
      case 'prod':
        return kDebugMode ? PagUrlBase.dOresvcUrl : PagUrlBase.rProdOresvcUrl;
      case 'test':
        return kDebugMode ? PagUrlBase.dOresvcUrl : PagUrlBase.rTestOresvcUrl;
      case 'dev':
        return kDebugMode ? PagUrlBase.dOresvcUrl : PagUrlBase.rDevOresvcUrl;
      default:
        return kDebugMode ? PagUrlBase.dOresvcUrl : PagUrlBase.rDevOresvcUrl;
    }
  }

  String getProjectHostDestPortal(MdlPagUser? loggedInUser) {
    PagPortalProjectScope activeProjectScope = PagPortalProjectScope.none;
    if (loggedInUser != null) {
      if (loggedInUser.selectedScope.projectProfile != null) {
        activeProjectScope =
            loggedInUser.selectedScope.projectProfile!.portalProjectScope;
      }
    }
    switch (activeProjectScope) {
      case PagPortalProjectScope.GI_DE:
        return kDebugMode
            ? PagUrlBase.dDestPortalEvs2cp
            : PagUrlBase.rDestPortalEvs2cp;
      case PagPortalProjectScope.PA_EMS:
        return kDebugMode
            ? PagUrlBase.dDestPortalEvs2cp
            : PagUrlBase.rDestPortalEvs2cp;
      default:
        return kDebugMode
            ? PagUrlBase.dDestPortalEvs2cp
            : PagUrlBase.rDestPortalEvs2cp;
    }
  }
}

class PagUrlBase {
  //host
  static const String _dDestPortalEvs2cp = 'https://cp2test.evs.com.sg';
  static const String _rDestPortalEvs2cp = 'https://cp2.evs.com.sg';

  static const String _rProdUsersvcUrl = 'https://usersvc2.web-ems.com';
  static const String _rTestUsersvcUrl = 'https://test-usersvc2.web-ems.com';
  static const String _rDevUsersvcUrl = 'https://dev-usersvc2.evs.com.sg';

  static const String _dPpmsvcUrl = 'http://localhost:8066';
  static const String _rProdPpmsvcUrl = 'https://ppmsvc.web-ems.com';
  static const String _rTestPpmsvcUrl = 'https://test-ppmsvc.web-ems.com';
  static const String _rDevPpmsvcUrl = 'https://dev-ppmsvc.evs.com.sg';

  static const String _dOresvcUrl = 'http://localhost:8018';
  static const String _rProdOresvc = 'https://oresvc2.web-ems.com';
  static const String _rTestOresvc = 'https://test-oresvc2.web-ems.com';
  static const String _rDevOresvc = 'https://dev-oresvc2.evs.com.sg';
  static const String _rDevOresvcNTU = _rDevOresvc;
  static const String _rProdOresvcUrlNTU = 'https://ore-ntu.evs.com.sg';
  static const String _rDevOresvcUrlSMRT = _rDevOresvc;
  static const String _rProdOresvcUrlSMRT = 'https://ore-smrt.web-ems.com';
  static const String _rProdOresvcUrlCwNus =
      'https://oresvc-cw-nus.web-ems.com';
  static const String _rDevOresvcUrlCwNus = _rDevOresvc;

  static const String _dUsersvcUrl =
      // 'http://13.228.16.206:8081';
      // 'http://3.1.141.233:8081';
      'http://localhost:8081';

  static get dDestPortalEvs2cp => _dDestPortalEvs2cp;
  static get rDestPortalEvs2cp => _rDestPortalEvs2cp;

  static get dUsersvcUrl => _dUsersvcUrl;
  static get rProdUsersvcUrl => _rProdUsersvcUrl;
  static get rTestUsersvcUrl => _rTestUsersvcUrl;
  static get rDevUsersvcUrl => _rDevUsersvcUrl;

  static get dPpmsvcUrl => _dPpmsvcUrl;
  static get rProdPpmsvcUrl => _rProdPpmsvcUrl;
  static get rTestPpmsvcUrl => _rTestPpmsvcUrl;
  static get rDevPpmsvcUrl => _rDevPpmsvcUrl;

  static get dOresvcUrl => _dOresvcUrl;
  static get rProdOresvcUrl => _rProdOresvc;
  static get rTestOresvcUrl => _rTestOresvc;
  static get rDevOresvcUrl => _rDevOresvc;
  static get rProdOresvcUrlNTU => _rProdOresvcUrlNTU;
  static get rDevOresvcUrlNTU => _rDevOresvcNTU;
  static get rProdOresvcUrlSMRT => _rProdOresvcUrlSMRT;
  static get rDevOresvcUrlSMRT => _rDevOresvcUrlSMRT;
  static get rProdOresvcUrlCwNus => _rProdOresvcUrlCwNus;
  static get rDevOresvcUrlCwNus => _rDevOresvcUrlCwNus;

  //user service endpoints
  static const String eptUsersvcGetAppToken = '/auth/get_evs2up_app_token';
  static const String eptUsersvcGetAclSetting = '/auth/get_acl_setting';
  static const String eptUsersvcGetPgk = '/auth/get_pgk';
  static const String eptUsersvcRegister = '/register';
  static const String eptGetVisibleRoleList = '/get_visible_role_list';
  static const String eptGetUserRoleList = '/get_user_role_list';
  static const String eptSetUserRoleList = '/set_user_role_list';
  static const String eptUsersvcUpdateProfile = '/update_profile';
  static const String eptUsersvcUpdateKeyVal = '/ops/update_key_val';
  static const String eptUsersvcCheckUnique = '/check_unique';
  static const String eptUsersvcLogin = '/login';
  static const String eptUsersvcListUsers = '/ops/list_users';
  static const String eptUsersvcUpdateUsers = '/ops/update_users';
  static const String eptUsersvcUpdateUserPassword = '/ops/update_user_pwd';
  static const String eptUsersvcGetRoleList = '/ops/get_role_list';
  static const String eptUsersvcGetScopeList = '/ops/get_scope_list';
  static const String eptUsersvcGetRoleProfile = '/ops/get_role_profile';
  static const String eptUsersvcUpdateRoles = '/ops/update_roles';
  static const String eptUsersvcBatchReg = '/ops/batch_register';
  static const String eptUsersvcGetPermissionList = '/ops/get_permission_list';
  static const String eptUsersvcUpdateRolePerm = '/ops/update_role_permission';
  static const String eptUsersvcUpdateUserRole = '/ops/update_user_role';
  static const String eptUsersvcCheckExists = '/check_exists';
  static const String eptUsersvcForgotPassword = '/forgot_password';
  static const String eptUsersvcResetPassword = '/reset_password';
  static const String pathApplySvcToken = 'auth/apply_svc_token';
  static const String eptUsersvcApplySvcToken = '/$pathApplySvcToken';
  static const String eptUsersvcPollingUserBatchOpProgress =
      '/ops/progress_update';
  static const String eptUsersvcGetUserKeyVal = '/ops/get_user_key_val';
  static const String eptUsersvcSsoVerifyEmailAddress = '/sso/verify_email';
  static const String eptOpResetUserPassword = '/ops/reset_user_password';

  //ppmsvc endpoints
  // static const String eptGetPortalTargetStatus = '/get_portal_target_status';
  // static const String eptSetPortalTargetStatus = '/set_portal_target_status';

  //oresvc2 endpoints
  static const String eptCheckAcl = '/acl/check_acl';
  static const String eptCheckAcl2 = '/acl/check_acl2';

  //scope
  static const String eptCreateScope = '/scope/create_scope';
  static const String eptDeleteScope = '/scope/delete_scope';
  static const String eptGetUserRoleScopeList =
      '/scope/get_user_role_scope_list';
  static const String eptGetLocationGroupLocationList =
      '/scope/get_location_group_location_list';
  static const String eptGetScopeChildrenList =
      '/scope/get_scope_children_list';

  //top stat
  static const String eptGetTopStat = '/dashboard/get_top_stat';
  static const String eptGetProportionStat = '/dashboard/get_proportion_stat';
  static const String eptGetTrendingStat = '/dashboard/get_trending_stat';
  static const String eptGetRankingStat = '/dashboard/get_ranking_stat';

  //list
  // static const String eptGetListInfoList = '/list/get_list_info_list';
  static const String eptGetListInfoList2 = '/list/get_list_info_list2';
  static const String eptGetFilterValueList = '/list/get_filter_value_list';

  //item
  static const String eptGetItemList = '/item/get_item_list';
  static const String eptGetAmgrLogo = '/item/get_amgr_logo';
  static const String eptGetLandlordLogo = '/item/get_landlord_logo';
  static const String eptGetItemList2 = '/item/get_item_list2';
  static const String eptGetItemInfo = '/item/get_item_info';
  static const String eptCheckItemExists = '/item/check_item_exists';
  static const String eptGetItemKeyValList = '/item/get_item_key_val_list';
  static const String eptDeleteItem = '/item/delete_item';
  static const String eptUpdateItemLcStatus = '/item/update_item_lc_status';

  // acl
  static const String eptAclGate = '/acl/acl_gate';
  static const String eptGetResTypeInfoList = '/acl/get_res_type_info_list';
  static const String eptCreateResourceType = '/acl/create_resource_type';
  static const String eptDeleteResourceType = '/acl/delete_resource_type';
  static const String eptCreateAclItem = '/acl/create_acl_item';
  static const String eptGetAclScopeResList2 = '/acl/perm/get_scope_res_list2';
  static const String eptCreateAclPermission2 = '/acl/perm/create_permission2';
  static const String eptDeleteAclRes = '/acl/delete_res';
  static const String eptDeleteAclPerm = '/acl/delete_perm';
  static const String eptDeleteAclPolicy = '/acl/delete_policy';
  static const String eptGetRoleScopePolicyList =
      '/acl/role/get_role_scope_policy_list';
  static const String eptUpdateRolePolicyList =
      '/acl/role/update_role_policy_list';
  static const String eptGetPolicyScopePermList =
      '/acl/policy/get_policy_scope_perm_list';
  static const String eptUpdatePolicyPermList =
      '/acl/policy/update_policy_perm_list';
  static const String eptGetPermScopeResList =
      '/acl/perm/get_perm_scope_res_list';
  static const String eptUpdatePermResList = '/acl/perm/update_perm_res_list';

  //job
  // static const String eptPostJob = '/job/post_job';
  static const String eptGetJobTypeSubList = '/job/get_job_type_sub_list';
  static const String eptSetJobTypeSubList = '/job/set_job_type_sub_list';

  //ems
  static const String eptGetMeterListAmrInfo = '/ems/get_meter_list_amr_info';

  static const String eptGetUserTenantList = '/ems/tenant/get_user_tenant_list';
  static const String eptSetUserTenantList = '/ems/tenant/set_user_tenant_list';
  static const String eptGetTenantUserList = '/ems/tenant/get_tenant_user_list';
  static const String eptSetTenantUserList = '/ems/tenant/set_tenant_user_list';

  // ems/fin
  // static const String eptBatchOpFinPostPayment =
  // '/ems/fin/batch_op/post_payment';
  // '/batch_op/do_op';
  static const String eptFinMatchPayment = '/ems/fin/match_payment';
  static const String eptFinGetPaymentApplyInfo =
      '/ems/fin/get_payment_apply_info';
  static const String eptGetPaymentMatchOpInfo =
      '/ems/fin/get_payment_match_op_info';
  static const String eptCommitPaymentApply = '/ems/fin/commit_payment_apply';
  static const String eptCreateAdjustmentNote =
      '/ems/fin/create_adjustment_note';
  static const String eptUpdateMissingSoaBuckets =
      '/ems/fin/update_missing_soa_buckets';

  // Tariff Package Manager
  static const String eptGetTariffPackageTariffRateInfo =
      '/ems/tariff_package/get_tariff_package_tariff_rate_info';
  static const String eptSetTariffPackageTariffRateInfo =
      '/ems/tariff_package/set_tariff_package_tariff_rate_info';
  static const String eptAddTariffPackageTariffRate =
      '/ems/add_tariff_package_tariff_rate';
  static const String eptDeleteTariffPackageTariffRate =
      '/ems/delete_tariff_package_tariff_rate';

  static const String eptPagCreateTariffPackage =
      '/ems/tariff_package/create_tariff_package';
  static const String eptPagGetTariffPackageTenantList =
      '/ems/tariff_package/get_tariff_package_tenant_list';
  static const String eptPagGetTariffPackageScopeTenantList =
      '/ems/tariff_package/get_tariff_package_scope_tenant_list';
  static const String eptUpdateTariffPackageTenantList =
      '/ems/tariff_package/update_tariff_package_tenant_list';
  static const String eptGetTpRateBillList =
      '/ems/tariff_package/get_tp_rate_bill_list';
  static const String eptPagGetTariffPackageTenantAssignment =
      '/ems/tariff_package/get_tariff_package_tenant_assignment';

  // Tenant Manager
  static const String eptPagCreateTenant = '/ems/tenant/create_tenant';
  static const String eptPagGetTenantOnbInfo = '/ems/tenant/get_tenant_onb_info';
  static const String eptPagSaveTenantOnbInfo = '/ems/tenant/save_tenant_onb_info';
  static const String eptPagOffboardTenant = '/ems/tenant/offboard_tenant';
  static const String eptPagGetTenantOffbInfo =
      '/ems/tenant/get_tenant_offb_info';
  static const String eptPagUpdateTenantOffbInfo =
      '/ems/tenant/update_tenant_offb_info';
  static const String eptPagGetTenantMeterGroupList =
      '/ems/tenant/get_tenant_meter_group_list';
  static const String eptPagGetTenantScopeMeterGroupList =
      '/ems/tenant/get_tenant_scope_meter_group_list';
  static const String eptPagGetTenantScopeBciList =
      '/ems/tenant/get_tenant_scope_bci_list';
  static const String eptPagUpdateTenantMeterGroupList =
      '/ems/tenant/update_tenant_meter_group_list';
  static const String eptPagGetMeterTenantAssignment =
      '/ems/tenant/get_meter_tenant_assignment';
  static const String eptPagGetTenantMeterAssignment =
      '/ems/tenant/get_tenant_meter_assignment';
  static const String eptGetTenantSoA = '/ems/fin/get_tenant_soa';

  // BCI
  static const String eptPagCreateBillingCostItem =
      '/ems/billing_cost_item/create_billing_cost_item';
  static const String eptPagGetBillingCostItemTenantList =
      '/ems/billing_cost_item/get_billing_cost_item_tenant_list';
  static const String eptPagGetBciScopeTenantList =
      '/ems/billing_cost_item/get_billing_cost_item_scope_tenant_list';
  static const String eptUpdateBciTenantAssignment =
      '/ems/billing_cost_item/update_bci_tenant_assignment';
  static const String eptGetBillingCostItemTenantAssignment =
      '/ems/billing_cost_item/get_billing_cost_item_tenant_assignment';

  //Billing Manager
  static const String eptGetBill = '/ems/billing/get_bill';
  static const String eptGenBill = '/ems/billing/gen_bill';
  static const String eptGetManualMeterIntervals =
      '/ems/billing/get_manual_meter_intervals';
  static const String eptCheckTpRateInfo = '/ems/billing/check_tp_rate_info';
  static const String eptGetReleaseCandidate = '/ems/billing/get_rc';
  static const String eptReleaseBills = '/ems/billing/release_bills';
  static const String eptGetUsageFactor = '/ems/billing/get_usage_factor';
  static const String eptBlastBillingNotification =
      '/ems/billing/blast_billing_notification';
  static const String eptBatchOpBill = '/ems/billing/batch_op_bill';
  static const String eptUpdateBillLcStatus =
      '/ems/billing/update_bill_lc_status';

  // Meter Group Manager
  static const String eptPagCreateMeterGroup =
      '/ems/meter_group/create_meter_group';
  static const String eptPagDeleteMeterGroup =
      '/ems/meter_group/delete_meter_group';
  static const String eptPagGetMeterGroupMetertList =
      '/ems/meter_group/get_meter_group_meter_list';
  // static const String eptGetMeterMeterGroupAssignment =
  //     '/ems/meter_group/get_meter_meter_group_assignment';
  static const String eptPagGetEmsMeterGroupScopeMeterList =
      '/ems/meter_group/get_ems_meter_group_scope_meter_list';
  static const String eptChangeMeterInfo = '/ems/meter_group/get_change_meter_info';
  static const String eptChangeMeters = '/ems/meter_group/change_meters';
  static const String eptUpdateEmsMeterGroupMeterList =
      '/ems/meter_group/update_ems_meter_group_meter_list';

  // AM - Device Manager
  static const String eptPagCreateDevice = '/am/device/create_device';
  static const String eptPagCreateDevice2 = '/am/device/create_device2';

  static const String eptGetMeterResetInfo = '/am/device/get_meter_reset_info';
  static const String eptAddMeterReset = '/am/device/add_meter_reset';
  static const String eptDeleteMeterReset = '/am/device/delete_meter_reset';

  // AM - Comms Manager
  static const String eptAmCommsUpdateDeviceLinkage =
      '/am/comms/update_device_linkage';
  static const String eptAmCommsCheckDeviceLinkage =
      '/am/comms/check_device_linkage';

  static const String eptPagCreateOrg = '/am/org/create_org';

  // AM - Meter Group
  // static const String eptPagAmCreateMeterGroup = '/am/create_meter_group';
  // static const String eptPagAmGetMeterGroupMetertList =
  //     '/am/get_meter_group_meter_list';
  // static const String eptPagAmGetMeterGroupScopeMeterList =
  //     '/am/get_meter_group_scope_meter_list';
  // static const String eptAmUpdateMetrGroupMeterList =
  //     '/am/update_meter_group_meter_list';
  static const String eptPagGetAmMeterGroupScopeMeterList =
      '/am/meter_group/get_am_meter_group_scope_meter_list';
  static const String eptUpdateAmMeterGroupMeterList =
      '/am/meter_group/update_am_meter_group_meter_list';

  //meter_ops
  static const String eptMeterOpGetManualMeterList =
      '/meter_ops/get_manual_meter_list';
  static const String eptMeterOpSubmitManualReadingList =
      '/meter_ops/submit_manual_reading_list';

  //fh
  static const String eptGetFhStat = '/fh/get_stat';
  static const String eptGetDeviceHealthInfo = '/fh/get_device_health_info';

  //ptw
  static const String eptGetDashboardPtwEventList =
      '/ptw_dashboard/get_event_list';
  static const String eptGetDashboardPtwApplicationList =
      '/ptw_dashboard/get_application_list';

  //vm
  static const String etpVmDashboardGetCameraList =
      '/vm_dashboard/get_camera_list';
  static const String etpVmDashboardGetEventList =
      '/vm_dashboard/get_event_list';
  static const String etpVmGetStreamPath = '/vm/get_stream_path';

  //keysvc
  static const String eptGetOaxLink = '/key/get_oax_link';

  //ct_lab
  static const String eptCtLabGetAccessToken = '/ct_lab/get_access_token';
  static const String eptCtLabGetTrending = '/ct_lab/get_trending';
  static const String eptCtLabGetEventList = '/ct_lab/get_event_list';

  //sacada
  static const String eptSacadaGetDataPointDef = '/scada/get_data_point_def';
  static const String eptScadaInfo = '/scada/get_scada_info';
  static const String eptSacadaGetData = '/scada/get_data';

  //m3
  static const String eptGetMmsSatus = '/m3/get_mms_status';
  static const String eptGetMeterRLS = '/m3/get_meter_rls';
  static const String eptGetMeterComm = '/m3/get_meter_comm';
  static const String eptTurnMeterOnOff = '/m3/turn_meter_on_off';
  static const String eptTurnAcLockOnOff = '/m3/turn_ac_lock_on_off';
  static const String eptGetMeterData = '/m3/get_meter_data';

  static const String eptCheckMeterDisplayname = '/check_meter_displayname';

  //ops_dashboard
  static const String eptGetActiveMeterCount =
      '/ops_dashboard/get_active_meter_count';
  static const String eptGetActiveKwhConsumption =
      '/ops_dashboard/get_active_kwh_consumption';
  static const String eptGetRecentTotalTopup =
      '/ops_dashboard/get_recent_total_topup';
  static const String eptGetTotalTopupHistory =
      '/ops_dashboard/get_total_topup_history';
  static const String eptGetActiveMeterCountHistory =
      '/ops_dashboard/get_active_meter_count_history';
  static const String eptGetAcitveUsageHistory =
      '/ops_dashboard/get_active_kwh_consumption_history';
  static const String eptGetRlsHistory = '/get_rls_history';
  static const String eptGetMonthToDateUsage =
      '/ops_dashboard/get_month_to_date_usage';
  static const String eptGetTopKwhUsageByBuilding =
      '/ops_dashboard/get_top_kwh_usage_by_building';

  static const String eptGetAllUsageHistory =
      '/ops_dashboard/get_all_usage_history';

  //ems_dashboard
  static const String eptEmsDashboardGetMeter3pStat =
      '/ems_dashboard/get_meter_3p_stat';
  static const String eptEmsDashboardGetSensorStat =
      '/ems_dashboard/get_sensor_stat';

  //tcm
  static const String eptGetCreditBalance = '/tcm/get_credit_balance';
  static const String eptAdjCredit = '/tcm/adj_credit';
  static const String eptGetCreditBalanceList = '/tcm/get_credit_balance_list';

  //batch_op
  static const String eptCheckOpList = '/batch_op/check_op_list';
  static const String eptDoBatchOp = '/batch_op/do_op';
  static const String eptPollingBatchOpProgress = '/batch_op/progress_update';
  static const String eptPollingAutogenProgress = '/batch_op/progress_update';
  static const String eptPollingBatchCreditOpProgress =
      '/batch_op/progress_update';
  static const String eptDoOpUpdateMultiKeyVal = '/key_val_update/do_op_multi';

  //credit_op
  static const String eptCreditOpDoOp = '/credit_op/do_op_batch_credit';
  //commision
  static const String eptCheckCommissionList =
      '/commission/check_commission_list';
  static const String eptDoCommission = '/commission/do_commission';
  static const String eptAutogen = '/commission/autogen';
  //bypass
  static const String eptGetMeterBypassPolicyList =
      '/bypass/get_meter_bypass_policy_list';
  static const String eptDoOpBypass = '/bypass/do_op';
  //cpc
  static const String eptGetMeterCpcPolicyList =
      '/cpc/get_meter_cpc_policy_list';
  static const String eptDoOpCpc = '/cpc/do_op';
  //detach/attach sn
  static const String eptDoDetach = '/attach_detach/do_detach_sn';
  static const String eptDoAttach = '/attach_detach/do_attach_sn';

  //key_val_update
  static const String eptGetMeterKeyValList =
      '/key_val_update/get_meter_key_val_list';
  static const String eptDoOpUpdateSingleKeyVal =
      '/key_val_update/do_op_single';
  static const String eptDoOpKeyValUpdate =
      '/key_val_update/do_op_key_val_update';
  //comm_data
  static const String eptCommDataGetRecentComsumption =
      '/comm_data/get_active_consumption';
  static const String eptCommDataGetMonthToDateUsageTotal =
      '/comm_data/get_month_to_date_consumption_total';
  static const String eptGetMeterInfo = '/get_meter_info';
  static const String eptGetItemHistory = '/item/get_item_history';

  static const String eptGetMeterKiv = '/get_meter_kiv';
  static const String eptGetRecentReadingInterval =
      '/get_recent_reading_interval';

  //fleet_stat
  static const String eptGetSiteStatHealth = '/fleet_stat/get_site_stat_health';
  static const String eptGetBuildingBlockReport =
      '/fleet_stat/get_building_block_report';
  static const String getFleetHealthHistorySnapshot =
      '/fleet_stat/get_health_history_snapshot';

  //meter_usage
  static const String eptGetMeterListUsageSummary =
      '/meter_usage/get_meter_list_usage_summary';
  static const String eptGetMeterListConsolidatedUsageHistory =
      '/meter_usage/get_meter_list_consolidated_usage_history';

  //set conc
  static const String eptGetAllConcIds = '/concentrator/get_all_conc_ids';

  //insert reading
  static const String eptDoOpInsertReadingData = '/reading/insert';

  //meter_list_search
  static const String eptListMeters = '/meter_list_search/list_meters';
  static const String eptGetBuildingList =
      '/meter_list_search/get_building_list';
  static const String eptGetConcList =
      '/meter_list_search/get_concentrator_list';
  static const String eptGetBlockList = '/meter_list_search/get_block_list';
  static const String eptGetLevelList = '/meter_list_search/get_level_list';
  static const String eptGetUnitList = '/meter_list_search/get_unit_list';

  static const String eptListItems = '/item_list_search/list_items';
  // static const String eptGetItemInfo = '/get_item_info';
  static const String eptPullItemLastReading = '/item_pull_last_reading';

  static const String eptUpdateMeterKeyVal = '/update_key_val';
  static const String eptOreCheckExists = '/check_exists';
  static const String eptOreCheckExists2 = '/check_exists2';
  // static const String eptGetPortalStatus = '/get_portal_status'; // This is used to check if the portal is under maintenance
  static const String eptGetPortalTargetStatus = '/get_portal_target_status';
  static const String eptGetVerion = '/get_version';
  static const String eptOreHello = '/hello';
  static const String eptGetSysVar = '/get_sys_var';

  //Tenant manager
  static const String eptCreateTenant = '/tenant/create_tenant';
  static const String eptUpdateTenantMeterGroups = '/tenant/update_items';
  static const String eptGetTenantMeterGroups = '/tenant/get_meter_groups';
  static const String eptGetMeterTenants = '/tenant/get_meter_tenants';
  static const String eptGetTenantMap = '/tenant/get_tenant_map';
  static const String eptGetUserTenant = '/tenant/get_user_tenant';
  static const String eptSetUserTenant = '/tenant/set_user_tenant';
  static const String eptCheckMainTenant = '/tenant/check_main_tenant';
  // static const String eptGetUserTenantList = '/tenant/get_user_tenant_list';
  static const String eptUpdateUserTenantList =
      '/tenant/update_user_tenant_list';

  //tenant_usage
  static const String eptGetTenantUsage = '/ems/tenant/get_tenant_usage';
  static const String eptGetTenantListConsolidatedUsageHistory =
      '/tenant_usage/get_tenant_list_consolidated_usage_history';

  // Tenant Dashboard
  static const String eptTenantGetActiveUsage =
      '/tenant_dashboard/get_active_usage';

  //meter group
  static const String eptCreateMeterGroup = '/meter_group/create_meter_group';
  static const String eptGetGroupMeters = '/meter_group/get_group_meters';
  // static const String eptGetMeterPercentage =
  //     '/meter_group/get_meter_percentage';
  static const String eptUpdateGroupItems = '/meter_group/update_items';
  static const String eptGetMeterGroupListUsageSummary =
      '/meter_group/get_meter_group_list_usage_summary';

  //tariff package
  static const String eptCreateTariffPackage =
      '/tariff_package/create_tariff_package';
  static const String eptGetRateRowList =
      '/tariff_package/get_package_rate_row_list';
  static const String eptUpdatePackageRateRowList =
      '/tariff_package/update_package_rate_row_list';
  static const String eptUpdateTariffPackageTenants =
      '/tariff_package/update_tariff_package_tenants';
  static const String eptGetTariffPackageTenantList =
      '/tariff_package/get_tariff_package_tenant_list';

  //alarm
  static const String eptGetAlarmStreamItem = '/alarm/get_alarm_stream_item';
  static const String eptGetAlarmList = '/alarm/get_alarm_list';
  static const String eptAckAlarm = '/alarm/ack';
  static const String eptCheckAlarmAck = '/alarm/check_ack';

  //Iwow
  static const String eptGetItemSnIwow = '/iwow/get_item_sn';

  //Job
  static const String eptPostJob = '/job/post_job';
  static const String eptPostJob2 = '/job/post_job2';
  static const String eptGetJobTypeSubs = '/job/get_job_type_subs';
  static const String eptAddJobTypeSub = '/job/add_job_type_sub';
  static const String eptDeleteJobTypeSub = '/job/delete_job_type_sub';
  static const String getLastManualTrigger = '/job/get_last_manual_trigger';
  static const String eptUpdateLastManualTrigger =
      '/job/update_last_manual_trigger';

  // Role
  static String eptPagCreateRole = '/role/create_role';
}
