// Copyright 1998-2019 Epic Games, Inc. All Rights Reserved.

using System.Collections.Generic;
using Gauntlet;


namespace UnrealGame
{

	public class HorizonFrameworkDemoTestConfig : UnrealTestConfiguration
	{
		/// <summary>
		/// Map to use
		/// </summary>

		
		[AutoParam]
		public string AdditionalCommandLine = "";
		[AutoParam]
		public string AdditionalCommandLine2 = "-d3d12";
		

        /// <summary>
        /// Applies these options to the provided app config
        /// </summary>
        /// <param name="AppConfig"></param>
        public override void ApplyToConfig(UnrealAppConfig AppConfig, UnrealSessionRole ConfigRole, IEnumerable<UnrealSessionRole> OtherRoles)
		{
			base.ApplyToConfig(AppConfig, ConfigRole, OtherRoles);

			AppConfig.CommandLine += " -FORCELOGFLUSH";
			AppConfig.CommandLine += AdditionalCommandLine;
			AppConfig.CommandLine += " " + AdditionalCommandLine2;
			
	
		}
	}
	public class HorizonFrameworkDemoTest : UnrealTestNode<HorizonFrameworkDemoTestConfig>
	{
		public HorizonFrameworkDemoTest(UnrealTestContext InContext) : base(InContext)
		{
		}

		public override HorizonFrameworkDemoTestConfig GetConfiguration()
		{
			HorizonFrameworkDemoTestConfig Config = base.GetConfiguration();
			Config.MaxDuration = Context.TestParams.ParseValue("MaxDuration", 3000);

			bool IsEditorBuild = string.Equals(Context.Options.Build, "editor", System.StringComparison.OrdinalIgnoreCase)
				|| Context.TestParams.ParseParam("editor");
			Config.RequireRole(IsEditorBuild ? UnrealTargetRole.Editor : UnrealTargetRole.Client);

			return Config;
		}

	}

}
