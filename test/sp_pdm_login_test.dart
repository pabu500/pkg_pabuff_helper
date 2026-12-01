@TestOn('browser')
library;

import 'package:buff_helper/pag_helper/def_helper/dh_pag_acl.dart';
import 'package:buff_helper/pag_helper/def_helper/dh_page_route.dart';
import 'package:buff_helper/pag_helper/def_helper/project_helper.dart';
import 'package:buff_helper/pag_helper/model/acl/mdl_pag_role.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_app_config.dart';
import 'package:buff_helper/pag_helper/model/mdl_pag_user.dart';
import 'package:buff_helper/pag_helper/pag_project_repo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SP PDM post-login selects its assigned project and AM route', () {
    const roleName = 'project-admin-sp-pdm';
    final role = MdlPagRole.fromJson({
      'id': '1',
      'name': roleName,
      'portal_type': 'pag-console',
      'home_pr': 'amScopeManager',
    });
    final user = MdlPagUser(username: 'test-sppdm', roleList: [role]);
    final config = MdlPagAppConfig(
      portalType: PagPortalType.pagConsole,
      lazyLoadScope: '',
      loadDashboard: true,
      userSvcEnv: 'dev',
      oreSvcEnv: 'dev',
      activePortalPagProjectScopeList: activePortalPagProjectScopeList,
    );
    user.populateRoleScope([
      {
        'name': roleName,
        'role_project_scope_list': [
          {
            'project_id': '15',
            'project_name': 'sp_pdm',
            'project_label': 'SP PDM',
            'portal_type': 'pag-console',
            'project_timezone': '8',
            'project_currency': 'SGD',
            'project_lat': '1.3521',
            'project_lng': '103.8198',
            'project_map_zoom': '11.6',
            'project_asset_folder': 'assets/images/project/sp_pdm',
            'project_scope_list': [
              {
                'scope_info': {
                  'is_wildcard': 'true',
                  'item_info': <String, dynamic>{
                    'id': '1',
                    'name': 'sg-test',
                    'label': 'Test group',
                  },
                  'site_list': [
                    {
                      'scope_info': {
                        'is_wildcard': 'true',
                        'item_info': {
                          'id': '1',
                          'name': 's-test',
                          'label': 'Test site',
                          'timezone': '8',
                        },
                      },
                    },
                  ],
                },
              },
            ],
            'config_info': [
              {
                'portal_type': 'pag-console',
                'app': [
                  {
                    'am': {
                      'home_page_route': 'amScopeManager',
                      'app_home_page_route': 'amScopeManager',
                    },
                  },
                ],
              },
            ],
          },
        ],
      },
    ], config);
    final profile = user.selectedScope.projectProfile!;
    expect(profile.portalProjectScope, PagPortalProjectScope.SP_PDM);
    expect(
      activePortalPagProjectScopeList,
      contains(profile.portalProjectScope),
    );
    expect(user.getSelectedRoleProjectProfileList().single, same(profile));
    expect(user.selectedScope.siteProfile!.name, 's-test');
    expect(profile.homePageRoute, PagPageRoute.amScopeManager);
  });
}
